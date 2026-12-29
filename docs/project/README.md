# Project record

The record of this project. This file holds the map, the state and the plan; decisions are in `DECISIONS.md`, the
history in `HISTORY.md`. `BRIEF.md` is the short version for the owner.
Built on 2026-11-29 from the repository, its documents and the local handover summary of the earlier chat sessions.
Facts taken only from that summary are marked *(handover, not verified)*.

## Map

**What it is:** `cros-fprintd`, a Python service that provides the `net.reactivated.Fprint` D-Bus interface in place of
the stock `fprintd` and drives the ChromeOS fingerprint MCU through `/dev/cros_fp`. Target: Samsung Galaxy Chromebook
(Kohaku), Fedora. Alpha. Public repository `greedgoddess/kohaku-fprintd-daemon`, MIT.

| Path | Holds |
| --- | --- |
| `cros-fprintd` | The daemon |
| `install.sh` | Requirement checks, install, upgrade, rollback, uninstall |
| `systemd/`, `udev/` | Service unit and the udev rule that starts it |
| `scripts/make-release.sh` | Reproducible release tarball from a signed tag |
| `tests/` | Fake-chip D-Bus tests, installer tests, documentation tag check (`tests/run-fake-tests.sh`) |
| `tools/` | `fpprobe` (chip probes), `monitor` (availability and standby log), `crfpmoc-test` |
| `docs/` | `CODE.md` (code map for the `[doc:<id>]` tags), `SUSPEND.md`, `FIELD-TEST.md`, `CRFPMOC.md`, `AI-DISCLOSURE.md` |
| `docs/project/` | This record and `BRIEF.md` |
| `AGENTS.md` | Project rules for agents (`CLAUDE.md` links to it); not approved by the owner |
| `docs/packages/` | Work-package specs for development sub-threads (none yet) |

**Locations outside the repository:**

- `.claude/handover.md`: handover summary of the earlier claude.ai chat sessions; in the project folder, excluded through
  `.git/info/exclude`.
- `/home/dev/.claude/projects/-home-dev--t3-projects-kohaku-fprintd-daemon/`: the agent's memory and session folder.
- GitHub releases of `greedgoddess/kohaku-fprintd-daemon`: the published tarballs (`kohaku-fprintd.tar.gz` and its
  `.sha256`).
- The owner's Chromebook: all hardware tests. This host has no fingerprint MCU.

**Threads and roles** (details in `AGENTS.md`, D7):

- Master thread `Fprintd-Claude` in T3 Code: designs, package specs, this record, reviews; small work itself.
- Development sub-threads: none running.
- Owner (`greedgoddess`): decisions, hardware tests, merges into `main`, tags and releases.
- External review: ChatGPT, through the owner *(handover, not verified)*. No reviewer thread in T3 Code.
- Linked by global exception E2 with a machine repository that installs this project's releases. That project's
  details are kept out of this repository (D6).

## State

As of 2026-12-29.

- **Released:** v1.0.0-alpha.3 (tag on `8826476`), published 2026-11-13; GitHub's `releases/latest` returned it on
  2026-11-29 (checked with `gh`).
- **Open topics:**
  1. **Unattended installer** (D5), branch `installer-non-interactive`, pushed: `install.sh --non-interactive` with
     exit codes 3 (S0ix not yet reached since boot) and 4 (a reader supported by the stock fprintd is connected); the
     release's `VERSION` file installed to `/usr/local/share/cros-fprintd/VERSION`. `tests/run-fake-tests.sh` passes
     on this host (2026-12-29). Not tested on the device. Waits for the owner: review, merge into `main`, tag and
     publish v1.0.0-alpha.4. Suggested release note: "Installer: `--non-interactive` for unattended installs, with
     exit codes 3 (S0ix not yet reached since boot) and 4 (a reader supported by the stock fprintd is connected); the
     installed release is recorded in `/usr/local/share/cros-fprintd/VERSION`."
  2. **Linked machine repository:** after alpha.4 is published, tell its thread the release number. It relies on
     `releases/latest` (no prerelease flag), the asset name `kohaku-fprintd.tar.gz` with one top folder holding
     `install.sh` and `cros-fprintd`, and upgrades in place that keep the fingers.
  3. **Agent rules:** `AGENTS.md` (with the master/sub-thread roles of D7) waits for the owner's approval; it merges
     with topic 1.
  4. **CI protections:** Gitleaks plus a generic privacy check, personal search terms only in a GitHub secret and a
     local pre-commit hook *(handover, not verified)*. Waits for the owner.
  5. **Forum announcement** after alpha.3 *(handover; not verified whether posted)*. Waits for the owner.
  6. **GitHub cache purge** of the rewritten history, optional *(handover)*. Waits for the owner.
- **Deferred:** none.

## Plan

- **Goal:** fingerprint unlock (enrolment, verification, `sudo`, GNOME lock screen, after suspend) on Kohaku with
  Fedora, without compiling, until the upstream libfprint `crfpmoc` driver works on this hardware.
- **Current phase: alpha.** Exit criteria are not defined by the owner yet.
- **Out of scope:** S3 deep sleep (D1); boards other than Kohaku without the explicit override (D4); readers other
  than the ChromeOS fingerprint MCU while installed.

