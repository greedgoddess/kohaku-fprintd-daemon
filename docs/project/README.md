# Project record

The record of this project: map, state, plan, decisions and history. `BRIEF.md` is the short version for the owner.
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
| `CLAUDE.md` | Project rules for agents; untracked seed, not approved by the owner |

**Locations outside the repository:**

- `.claude/handover.md`: handover summary of the earlier claude.ai chat sessions; in the project folder, excluded through
  `.git/info/exclude`.
- `/home/dev/.claude/projects/-home-dev--t3-projects-kohaku-fprintd-daemon/`: the agent's memory and session folder.
- GitHub releases of `greedgoddess/kohaku-fprintd-daemon`: the published tarballs (`kohaku-fprintd.tar.gz` and its
  `.sha256`).
- The owner's Chromebook: all hardware tests. This host has no fingerprint MCU.

**Threads and roles:**

- Developer: the Claude Code thread in T3 Code for this project (code, tests, documentation, this record).
- Owner (`greedgoddess`): decisions, hardware tests, tags and releases.
- External review: ChatGPT, through the owner *(handover, not verified)*. No reviewer thread is set up in T3 Code.
- Linked by global exception E2 with a machine repository that installs this project's releases. That project's
  details are kept out of this repository (decision D6).

## State

As of 2026-11-29.

- **Released:** v1.0.0-alpha.3 (tag on `8826476`), published on GitHub 2026-11-13, not marked as a prerelease; GitHub's
  `releases/latest` returns it (checked 2026-11-29 with `gh`).
- **In progress:** branch `installer-non-interactive`: `install.sh --non-interactive` with exit codes 3 (S0ix not yet
  reached since boot) and 4 (a reader supported by the stock fprintd is connected), and the release's `VERSION` file
  installed to `/usr/local/share/cros-fprintd/VERSION` (D5). Installer tests and the tag check pass on this host. The
  fake daemon D-Bus suites in `tests/run-fake-tests.sh` were not run: this host lacks Python's `gi` module
  (PyGObject). Not tested on the device.
- **Next steps:**
  1. Owner: install `python3-gi` on this host (Debian 13) or approve its installation, so the full local test run
     can pass and the branch can be pushed.
  2. Owner: review and merge `installer-non-interactive`, then tag and publish v1.0.0-alpha.4. Suggested release note:
     "Installer: `--non-interactive` for unattended installs, with exit codes 3 (S0ix not yet reached since boot) and
     4 (a reader supported by the stock fprintd is connected); the installed release is recorded in
     `/usr/local/share/cros-fprintd/VERSION`."
  3. Developer: after the release, tell the linked machine-repository thread the release number.
- **Waiting for the owner:**
  - Approve, edit or drop the `CLAUDE.md` seed, and decide whether it is committed.
  - CI protections: Gitleaks plus a generic privacy check, with personal search terms only in a GitHub secret and a
    local pre-commit hook *(handover, not verified)*.
  - Forum announcement after alpha.3 *(handover, not verified whether posted)*.
  - Optional: ask GitHub Support to purge cached views of the rewritten history *(handover)*.

## Plan

- **Goal:** fingerprint unlock (enrolment, verification, `sudo`, GNOME lock screen, after suspend) on Kohaku with
  Fedora, without compiling, until the upstream libfprint `crfpmoc` driver works on this hardware.
- **Current phase: alpha.** Exit criteria are not defined by the owner yet.
- **Out of scope:** S3 deep sleep (D3); boards other than Kohaku without the explicit override (D4); readers other
  than the ChromeOS fingerprint MCU while installed.

## Decisions

Decisions D1 to D4 predate this record; the owner's own words weren't preserved.

| No. | Date | Decision | Why | Who | Replaces |
| --- | --- | --- | --- | --- | --- |
| D1 | 2026-11-06 | Suspend-to-idle with S0ix is required; S3 deep sleep is unsupported (`ddc818b`, `docs/SUSPEND.md`) | After S3 the firmware leaves the MCU off until a full power-off | Owner, from hardware tests | Stop-on-suspend drop-in for S3 |
| D2 | 2026-11-13 | History of the public repositories rewritten to the account's no-reply identity; tags re-signed *(handover)* | Remove personal data from public history | Owner | — |
| D3 | 2026-11-13 | MIT licence without a copyright claim (`dc660a1`) | Much of the code is AI-written | Owner *(handover)* | MIT with a copyright line |
| D4 | 2026-11-13 | Installer refuses untested boards; `--allow-untested-board` overrides (`8826476`) | Only Kohaku is tested | Owner *(handover)* | No board check |
| D5 | 2026-11-29 | Add `--non-interactive` with distinct exit codes and install the release's `VERSION` file. Owner: "approve. this request came from me" | Unattended installs by configuration management | Owner | — |
| D6 | 2026-11-29 | Keep supporting the linked machine-repository thread, without putting information about that project into this repository. The owner's words name that project and are therefore not quoted here | Keep the public repository free of the private project's details | Owner | — |

## History

Tag dates are all 2026-11-13 because the tags were re-signed in the history rewrite (D2).

| Date | What | Commits |
| --- | --- | --- |
| 2026-11-06 | Daemon, installer, probes and suspend investigation; udev start rule | `74150fb`, `8acd721` |
| 2026-11 | v0.8.0 to v0.9.5: first release, S0ix monitoring, security review, fixes from external reviews 1 to 4 | `80a875a` … `bae231f` |
| 2026-11-07 to 13 | Field test, one week of daily use (`docs/FIELD-TEST.md`) | — |
| 2026-11-13 | v1.0.0-alpha.1: alpha status, AI disclosure, code map | `c88efe3` |
| 2026-11-13 | v1.0.0-alpha.2: licence without copyright claim | `dc660a1` |
| 2026-11-13 | v1.0.0-alpha.3: board check and override | `8826476` |
| 2026-11-29 | Project record created; answered a linked project's install questions; branch `installer-non-interactive` (D5) | this branch |
