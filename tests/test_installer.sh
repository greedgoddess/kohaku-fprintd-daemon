#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# [doc:tst-installer]
# Installer/uninstaller safety tests. Runs entirely inside a temporary directory:
# FPRINTD_CHECK_ROOT points the requirement checks at a fake /sys, FPRINTD_DESTDIR
# prefixes every installed path, and systemctl/udevadm/dnf are stubs. No root needed.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER="$HERE/../install.sh"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
FAILED=0
check() { if eval "$1"; then echo "PASS $2"; else echo "FAIL $2"; FAILED=1; fi; }

# --- fake system: supported configuration
fake_sys() {      # fake_sys <mem_sleep line>
    rm -rf "$T/sys"; mkdir -p "$T/sys/dev" "$T/sys/sys/class/dmi/id" "$T/sys/sys/firmware/acpi/tables" \
        "$T/sys/sys/power" "$T/sys/sys/bus/acpi/devices/INT33A1:00" "$T/sys/sys/kernel/debug/pmc_core"
    touch "$T/sys/dev/cros_fp"
    echo MrChromebox-2609.3 > "$T/sys/sys/class/dmi/id/bios_version"
    echo Google > "$T/sys/sys/class/dmi/id/sys_vendor"
    echo Kohaku > "$T/sys/sys/class/dmi/id/product_name"
    echo Kohaku > "$T/sys/sys/class/dmi/id/board_name"
    python3 -c "import struct; b=bytearray(276); struct.pack_into('<I', b, 112, 1 << 21); open('$T/sys/sys/firmware/acpi/tables/FACP','wb').write(b)"
    echo "$1" > "$T/sys/sys/power/mem_sleep"
    echo 123456 > "$T/sys/sys/kernel/debug/pmc_core/slp_s0_residency_usec"
}

# --- stubs
mkdir -p "$T/bin" "$T/svc"
cat > "$T/bin/systemctl" <<STUB
#!/bin/sh
S="$T/svc"
case "\$1 \$2" in
  "is-active --quiet") [ -f "\$S/active" ] ;;
  "is-active fprintd.service") if [ -f "\$S/fp_active" ]; then echo active; else echo inactive; exit 3; fi ;;
  "is-enabled fprintd.service")
      if [ -f "\$S/masked" ]; then echo masked; elif [ -f "\$S/rmasked" ]; then echo masked-runtime
      elif [ -f "\$S/fp_base" ]; then cat "\$S/fp_base"; elif [ -f "\$S/fp_enabled" ]; then echo enabled
      else echo static; fi ;;
  "mask fprintd.service") touch "\$S/masked" ;;
  "mask --runtime") touch "\$S/rmasked" ;;
  "unmask fprintd.service") rm -f "\$S/masked" "\$S/rmasked" ;;
  "enable fprintd.service") touch "\$S/fp_enabled" ;;
  "enable --runtime") echo enabled-runtime > "\$S/fp_base" ;;
  "start fprintd.service") touch "\$S/fp_active" ;;
  "stop fprintd.service") rm -f "\$S/fp_active" ;;
  "restart cros-fprintd.service") if [ -f "\$S/will_start" ]; then touch "\$S/active"; else rm -f "\$S/active"; fi ;;
  "disable --now") rm -f "\$S/active" ;;
  *) exit 0 ;;
esac
STUB
printf '#!/bin/sh\nexit 0\n' > "$T/bin/udevadm"
printf '#!/bin/sh\nexit 0\n' > "$T/bin/dnf"
chmod +x "$T/bin/"*
export PATH="$T/bin:$PATH"
D="$T/root"
run() { FPRINTD_CHECK_ROOT="$T/sys" FPRINTD_DESTDIR="$D" bash "$INSTALLER" "$@" </dev/null >"$T/out" 2>&1; }
BIN=$D/usr/local/libexec/cros-fprintd
UNIT=$D/etc/systemd/system/cros-fprintd.service
RULE=$D/etc/udev/rules.d/70-cros-fprintd.rules
DROPINS=$D/etc/systemd/system/cros-fprintd.service.d

echo "== unsupported configuration (deep sleep) is refused"
fake_sys "s2idle [deep]"; rm -rf "$D" "$T/svc"/*
run; rc=$?
check '[ $rc -ne 0 ]' "installer fails"
check '[ ! -e "$BIN" ] && [ ! -e "$UNIT" ]' "nothing installed"
check 'grep -q "deep sleep (S3) is not supported" "$T/out"' "reason is reported"

echo "== fresh install, service fails to start -> full rollback"
fake_sys "[s2idle] deep"; rm -rf "$D" "$T/svc"/*
run; rc=$?
check '[ $rc -ne 0 ]' "installer fails"
check 'grep -q "restoring the previous state" "$T/out"' "rollback announced"
check '[ ! -e "$BIN" ] && [ ! -e "$UNIT" ] && [ ! -e "$RULE" ]' "no files left behind"
check '[ ! -f "$T/svc/masked" ]' "stock fprintd unmasked again"

echo "== upgrade, new version fails to start -> previous version restored"
rm -rf "$D" "$T/svc"/*
mkdir -p "$(dirname "$BIN")" "$(dirname "$UNIT")" "$(dirname "$RULE")"
echo "OLD DAEMON" > "$BIN"; echo "OLD UNIT" > "$UNIT"; echo "OLD RULE" > "$RULE"
touch "$T/svc/masked" "$T/svc/active"
run; rc=$?
check '[ $rc -ne 0 ]' "installer fails"
check '[ "$(cat "$BIN")" = "OLD DAEMON" ] && [ "$(cat "$UNIT")" = "OLD UNIT" ] && [ "$(cat "$RULE")" = "OLD RULE" ]' \
      "previous files restored"
check '[ -f "$T/svc/masked" ]' "fprintd stays masked (it was masked before)"

echo "== successful install"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
mkdir -p "$DROPINS"; echo "legacy" > "$DROPINS/stop-on-suspend.conf"
run; rc=$?
check '[ $rc -eq 0 ]' "installer succeeds"
check 'cmp -s "$BIN" "$HERE/../cros-fprintd"' "daemon installed"
check '[ -e "$UNIT" ] && [ -e "$RULE" ]' "unit and udev rule installed"
check '[ -f "$T/svc/masked" ]' "stock fprintd masked"
check '[ ! -e "$DROPINS/stop-on-suspend.conf" ]' "legacy S3 drop-in removed"

echo "== uninstall keeps foreign drop-ins and the state, --purge removes the state"
mkdir -p "$DROPINS" "$D/var/lib/cros-fprintd"
echo "mine" > "$DROPINS/my-own.conf"; echo "legacy" > "$DROPINS/stop-on-suspend.conf"
echo seed > "$D/var/lib/cros-fprintd/seed"
run --uninstall; rc=$?
check '[ $rc -eq 0 ]' "uninstaller succeeds"
check '[ ! -e "$BIN" ] && [ ! -e "$UNIT" ] && [ ! -e "$RULE" ]' "project files removed"
check '[ -e "$DROPINS/my-own.conf" ]' "foreign drop-in kept"
check '[ ! -e "$DROPINS/stop-on-suspend.conf" ]' "own legacy drop-in removed"
check 'grep -q "didn.t create" "$T/out"' "kept drop-in is reported"
check '[ -e "$D/var/lib/cros-fprintd/seed" ]' "state kept without --purge"
check '[ ! -f "$T/svc/masked" ]' "stock fprintd unmasked"
run --uninstall --purge
check '[ ! -e "$D/var/lib/cros-fprintd" ]' "--purge removes the state"

echo "== administrator had masked fprintd on purpose -> stays masked after uninstall"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start" "$T/svc/masked"
run; run --uninstall
check '[ -f "$T/svc/masked" ]' "fprintd still masked"

echo "== administrator had enabled and started fprintd -> restored after uninstall"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start" "$T/svc/fp_enabled" "$T/svc/fp_active"
run
check '[ -f "$T/svc/masked" ] && [ ! -f "$T/svc/fp_active" ]' "fprintd masked and stopped while installed"
run --uninstall
check '[ ! -f "$T/svc/masked" ] && [ -f "$T/svc/fp_enabled" ] && [ -f "$T/svc/fp_active" ]' \
      "fprintd unmasked, enabled and running again"

echo "== failed fresh install restores an enabled, running fprintd"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/fp_enabled" "$T/svc/fp_active"
run
check '[ ! -f "$T/svc/masked" ] && [ -f "$T/svc/fp_enabled" ] && [ -f "$T/svc/fp_active" ]' \
      "fprintd unmasked, enabled and running again after rollback"

echo "== upgrade keeps the original record; install from an older version records 'unknown'"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start" "$T/svc/fp_enabled"
run; first="$(cat "$D/var/lib/cros-fprintd/installer-fprintd-state")"
run; second="$(cat "$D/var/lib/cros-fprintd/installer-fprintd-state")"
check '[ "$first" = "$second" ] && [ "${first%% *}" = enabled ]' "upgrade keeps the first record ($second)"
rm -f "$D/var/lib/cros-fprintd/installer-fprintd-state"
run
check '[ "$(cut -d" " -f1 "$D/var/lib/cros-fprintd/installer-fprintd-state")" = unknown ]' \
      "upgrade from a version without a record stores 'unknown'"
run --uninstall
check '[ ! -f "$T/svc/masked" ] && grep -q "wasn.t recorded\|unknown" "$T/out"' "unknown state: unmasked, as before"

echo "== runtime mask is restored as a runtime mask"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start" "$T/svc/rmasked"
run; run --uninstall
check '[ -f "$T/svc/rmasked" ] && [ ! -f "$T/svc/masked" ]' "masked-runtime restored (not a persistent mask)"

echo "== runtime enablement is restored as runtime enablement"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"; echo enabled-runtime > "$T/svc/fp_base"
run; rm -f "$T/svc/fp_base"; run --uninstall
check '[ "$(cat "$T/svc/fp_base" 2>/dev/null)" = enabled-runtime ] && [ ! -f "$T/svc/masked" ]' \
      "enabled-runtime restored"

echo "== runtime state from an earlier boot is not re-created"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start" "$T/svc/rmasked"
run; rm -f "$T/svc/rmasked"          # a reboot clears the runtime mask
sed -i 's/ [^ ]*$/ some-earlier-boot/' "$D/var/lib/cros-fprintd/installer-fprintd-state"
run --uninstall
check '[ ! -f "$T/svc/rmasked" ] && [ ! -f "$T/svc/masked" ]' "expired runtime mask not re-applied"

echo "== a state that can't be restored exactly is refused before any change"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"; echo linked > "$T/svc/fp_base"
run; rc=$?
check '[ $rc -ne 0 ] && grep -q "Nothing was changed" "$T/out"' "installer refuses 'linked'"
check '[ ! -e "$BIN" ] && [ ! -f "$T/svc/masked" ]' "nothing installed, fprintd untouched"

echo "== failure while recording the state rolls the installation back"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
mkdir -p "$D/var/lib"; echo "not a directory" > "$D/var/lib/cros-fprintd"
run; rc=$?
check '[ $rc -ne 0 ] && grep -q "restoring the previous state" "$T/out"' "installer fails and rolls back"
check '[ ! -e "$BIN" ] && [ ! -e "$UNIT" ] && [ ! -f "$T/svc/masked" ]' "no half-finished installation remains"

# --- board check and override
other_board() { echo "$1" > "$T/sys/sys/class/dmi/id/product_name"; echo "$1" > "$T/sys/sys/class/dmi/id/board_name"; }

echo "== another Chromebook is refused by default"
fake_sys "[s2idle] deep"; other_board Dratini; rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
run; rc=$?
check '[ $rc -ne 0 ] && grep -q "untested board .Google Dratini." "$T/out" && grep -q -- "--allow-untested-board" "$T/out"' \
      "refused, naming the board and the override"
check '[ ! -e "$BIN" ] && [ ! -f "$T/svc/masked" ]' "nothing installed"

echo "== --allow-untested-board installs on it, with a warning"
run --allow-untested-board; rc=$?
check '[ $rc -eq 0 ] && [ -e "$BIN" ] && grep -q "\[warn\] untested board" "$T/out"' "installed with a warning"

echo "== --check reports the board, with and without the override"
FPRINTD_CHECK_ROOT="$T/sys" bash "$INSTALLER" --check </dev/null >"$T/out" 2>&1; rc=$?
check '[ $rc -ne 0 ] && grep -q "\[FAIL\] untested board" "$T/out"' "--check fails on another board"
FPRINTD_CHECK_ROOT="$T/sys" bash "$INSTALLER" --check --allow-untested-board </dev/null >"$T/out" 2>&1; rc=$?
check '[ $rc -eq 0 ] && grep -q "\[warn\] untested board" "$T/out"' "--check --allow-untested-board passes with a warning"

echo "== the override doesn't relax the other requirements"
fake_sys "s2idle [deep]"; other_board Dratini; rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
run --allow-untested-board; rc=$?
check '[ $rc -ne 0 ] && [ ! -e "$BIN" ] && grep -q "deep sleep (S3) is not supported" "$T/out"' "S3 still refused"

echo "== Kohaku passes, matched case-insensitively"
fake_sys "[s2idle] deep"; other_board KOHAKU
FPRINTD_CHECK_ROOT="$T/sys" bash "$INSTALLER" --check </dev/null >"$T/out" 2>&1; rc=$?
check '[ $rc -eq 0 ] && grep -q "\[ok\]   board: Kohaku" "$T/out"' "KOHAKU accepted"

# --- other fingerprint readers
fake_hwdb() {
    mkdir -p "$T/sys/usr/lib/udev/hwdb.d"
    cat > "$T/sys/usr/lib/udev/hwdb.d/60-autosuspend-libfprint-2.hwdb" <<'HWDB'
# This file has been generated using fprint-list-udev-hwdb with all drivers enabled

# Supported by libfprint driver aes1610
usb:v08FFp1600*
 ID_AUTOSUSPEND=1
 ID_PERSIST=0

# Supported by libfprint driver goodixmoc
usb:v27C6p5840*
 ID_AUTOSUSPEND=1
 ID_PERSIST=0

# Known unsupported devices
usb:v1234p5678*
 ID_AUTOSUSPEND=1
 ID_PERSIST=0
HWDB
}
usb_device() {     # usb_device <name> <vendor> <product>
    mkdir -p "$T/sys/sys/bus/usb/devices/$1"
    echo "$2" > "$T/sys/sys/bus/usb/devices/$1/idVendor"; echo "$3" > "$T/sys/sys/bus/usb/devices/$1/idProduct"
}

echo "== a connected reader supported by the stock fprintd: install asks, no answer = no change"
fake_sys "[s2idle] deep"; fake_hwdb; usb_device 1-1 1d6b 0002; usb_device 1-2 27c6 5840
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
run; rc=$?
check '[ $rc -ne 0 ] && grep -q "27c6:5840 goodixmoc" "$T/out" && grep -q "Nothing was changed" "$T/out"' \
      "installer names the reader and stops"
check '[ ! -e "$BIN" ] && [ ! -f "$T/svc/masked" ]' "nothing installed, fprintd untouched"

echo "== ...answering yes installs anyway"
echo y | FPRINTD_CHECK_ROOT="$T/sys" FPRINTD_DESTDIR="$D" bash "$INSTALLER" >"$T/out" 2>&1; rc=$?
check '[ $rc -eq 0 ] && [ -e "$BIN" ] && [ -f "$T/svc/masked" ]' "installed after confirmation"

echo "== --check reports the reader as a note"
FPRINTD_CHECK_ROOT="$T/sys" bash "$INSTALLER" --check </dev/null >"$T/out" 2>&1
check 'grep -q "\[note\]" "$T/out" && grep -q "installed: 27c6:5840 goodixmoc" "$T/out"' "--check mentions the reader"

echo "== a device from the 'Known unsupported' section doesn't trigger the question"
fake_sys "[s2idle] deep"; fake_hwdb; usb_device 1-1 1d6b 0002; usb_device 1-3 1234 5678
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
run; rc=$?
check '[ $rc -eq 0 ] && ! grep -q "Install anyway" "$T/out"' "installs without asking"

# --- unattended use: --non-interactive and its exit codes
no_s0ix() { echo 0 > "$T/sys/sys/kernel/debug/pmc_core/slp_s0_residency_usec"; }

echo "== --non-interactive, S0ix not yet reached: exit 3, no prompt, nothing changed"
fake_sys "[s2idle] deep"; no_s0ix; rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
run --non-interactive; rc=$?
check '[ $rc -eq 3 ] && ! grep -q "needs a short test" "$T/out" && grep -q "S0ix not verified yet" "$T/out"' \
      "exit 3 without asking"
check '[ ! -e "$BIN" ] && [ ! -f "$T/svc/masked" ]' "nothing installed, fprintd untouched"
FPRINTD_CHECK_ROOT="$T/sys" bash "$INSTALLER" --check --non-interactive </dev/null >"$T/out" 2>&1; rc=$?
check '[ $rc -eq 3 ]' "--check --non-interactive also exits 3"

echo "== without --non-interactive the S0ix case is unchanged (declined test: exit 1)"
run; rc=$?
check '[ $rc -eq 1 ] && grep -q "needs a short test" "$T/out" && [ ! -e "$BIN" ]' "asks, then exit 1"

echo "== --non-interactive: an unmet requirement wins over S0ix pending (exit 1)"
fake_sys "s2idle [deep]"; no_s0ix; rm -rf "$D" "$T/svc"/*
run --non-interactive; rc=$?
check '[ $rc -eq 1 ] && [ ! -e "$BIN" ]' "exit 1, nothing installed"

echo "== --non-interactive, a reader the stock fprintd supports: exit 4, nothing changed"
fake_sys "[s2idle] deep"; fake_hwdb; usb_device 1-2 27c6 5840
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
echo y | FPRINTD_CHECK_ROOT="$T/sys" FPRINTD_DESTDIR="$D" bash "$INSTALLER" --non-interactive >"$T/out" 2>&1; rc=$?
check '[ $rc -eq 4 ] && grep -q "27c6:5840 goodixmoc" "$T/out" && ! grep -q "Install anyway" "$T/out"' \
      "exit 4 without reading an answer"
check '[ ! -e "$BIN" ] && [ ! -f "$T/svc/masked" ]' "nothing installed, fprintd untouched"
rm -rf "$T/sys/sys/bus/usb/devices"

echo "== --non-interactive, all requirements met: installs"
fake_sys "[s2idle] deep"; rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
run --non-interactive; rc=$?
check '[ $rc -eq 0 ] && [ -e "$BIN" ] && [ -f "$T/svc/masked" ]' "installed"

# --- installed version file, from a release tree that carries VERSION
SRC="$T/src"; VER=$D/usr/local/share/cros-fprintd/VERSION
rm -rf "$SRC"; mkdir -p "$SRC/systemd" "$SRC/udev"
cp "$INSTALLER" "$HERE/../cros-fprintd" "$SRC/"
cp "$HERE/../systemd/cros-fprintd.service" "$SRC/systemd/"; cp "$HERE/../udev/70-cros-fprintd.rules" "$SRC/udev/"
run_src() { FPRINTD_CHECK_ROOT="$T/sys" FPRINTD_DESTDIR="$D" bash "$SRC/install.sh" "$@" </dev/null >"$T/out" 2>&1; }

echo "== a release tree's VERSION is installed"
echo "v9.9.9-test 0000000000000000000000000000000000000000" > "$SRC/VERSION"
rm -rf "$D" "$T/svc"/*; touch "$T/svc/will_start"
run_src --non-interactive; rc=$?
check '[ $rc -eq 0 ] && cmp -s "$VER" "$SRC/VERSION"' "VERSION installed"

echo "== failed upgrade restores the previous VERSION"
echo "v9.9.10-test 1111111111111111111111111111111111111111" > "$SRC/VERSION"
rm -f "$T/svc/will_start"
run_src --non-interactive; rc=$?
check '[ $rc -eq 1 ] && grep -q "^v9.9.9-test " "$VER"' "previous VERSION restored"

echo "== install from a tree without VERSION removes the old one"
rm -f "$SRC/VERSION"; touch "$T/svc/will_start"
run_src --non-interactive; rc=$?
check '[ $rc -eq 0 ] && [ ! -e "$VER" ]' "stale VERSION removed"

echo "== uninstall removes VERSION and its folder"
echo "v9.9.9-test 0000000000000000000000000000000000000000" > "$SRC/VERSION"
run_src --non-interactive; run_src --uninstall; rc=$?
check '[ $rc -eq 0 ] && [ ! -e "$VER" ] && [ ! -d "$(dirname "$VER")" ]' "VERSION and folder removed"

echo "RESULT: $([ $FAILED -eq 0 ] && echo "ALL PASSED" || echo FAILED)"
exit $FAILED
