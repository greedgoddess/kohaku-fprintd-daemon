# kohaku-fprintd-daemon

A fingerprint daemon for the ChromeOS fingerprint chip, alpha. Rules for any agent working here; `CLAUDE.md` is a
symbolic link to this file. Read `docs/project/README.md` (map, state, plan) first, then `README.md`,
`docs/AI-DISCLOSURE.md`, `docs/CODE.md` and `docs/FIELD-TEST.md`; they are authoritative over this file.

Status of this file: written by Claude Code on 2026-11-29, restructured on 2026-12-29 for the master/sub-thread
roles. Not yet approved by the owner.

## Threads and roles

- **Master thread** `Fprintd-Claude`: the thread the owner works with. Writes designs, work-package specs and the
  project record (`docs/project/`), starts development sub-threads, reviews their branches. Does small work (a fix of
  a few lines, a record update) itself.
- **Development sub-threads:** started by the master thread as T3 Code worktree threads, titled after their package.
  One package each, with a spec in `docs/packages/<package>.md` (files, interfaces, exit criteria). Branch
  `dev/<package>`, own worktree. Run `tests/run-fake-tests.sh` before every push, then report branch, commit and
  results to the master thread. They don't change the design, the decisions or the record; questions go to the
  master thread. Archived once the package is merged or dropped. Parallel only where packages touch different files.
- **Merging:** the master thread reviews a `dev/<package>` branch, merges it into a feature branch, runs the full
  local test run on the result and pushes that branch. Only the owner merges into `main`.
- **Hardware:** everything that needs the fingerprint MCU runs on the owner's Chromebook. Agents prepare the test
  steps and record the owner's results.
- **Reviewer:** none in T3 Code. Earlier external reviews were done by ChatGPT through the owner.
- **Linked project:** a machine repository that installs this project's releases may message the master thread
  (global exception E2). Answer it; keep its details out of this repository.
- Larger designs go through the design vote of the global rules before they reach the owner.

## How to work

- The owner decides scope, behaviour, security posture and releases. Propose and record; never take an owner decision.
- A behaviour change that is not already decided needs the owner's decision first: stop, describe the change with
  evidence (the current rule, its test, the standard or hardware finding it rests on), propose an option, and wait.
- Small, reviewable commits on a feature or `dev/<package>` branch; the owner merges into `main`. Never push to the default branch, never create or
  sign tags, never rewrite published history.
- Ground logic in the standard, the specification or a real test on the device, not in memory of similar tools.
- Prefer maintained open-source and platform capabilities over new custom code; no proprietary or commercially
  licensed component may be required for any function.

## Evidence and reporting

- Report only what you actually ran. Never claim a test passed, an install worked or a guarantee holds without
  evidence. Separate executed evidence (command, commit, result) from unverified assumptions.
- A check that did not run is reported as not run, never as passed.
- Run the tests and every CI job or script locally, with the workflow's own commands, before pushing. If you cannot
  see the hosted CI result, say so.
- Every background task and wait loop has an overall timeout; wait on an exact process ID or name, never on a
  pattern match of the command line.
- Add the user-facing entry to the changelog in the same commit, where the project keeps one.

## AI assistance

- No comprehensive human code review has taken place. Never describe the code as human-reviewed, and never record,
  draft as final or imply a human approval. An AI review is input, never approval.
- Never attribute work to the owner merely because the owner requested or approved it. Describe the owner by role
  only; no name beyond the public handle.

## Conventions

- Put a documentation tag directly above every important block of this project's own code and keep its entry in the
  docs; the tag check below must pass. IDs are short, stable and carry a component prefix, never numbers. Do not tag
  or document third-party code.
- English for code, comments, documentation and UI text.
- Every shell command block written for the owner starts by changing into the right directory with an absolute path.

## Hard limits

- No secrets, certificates, tokens or personal data in the repository, in logs, in test fixtures, in screenshots or
  in documentation.
- Test and example data are obviously fictitious: example.com/.org/.net, `.example`, `.test`, `.invalid`;
  192.0.2.0/24, 198.51.100.0/24, 203.0.113.0/24, 2001:db8::/32; artificial GUIDs; invented names.
- Hardware findings come only from real tests on the owner's device. This host has no such device: never report hardware behaviour as tested here.
- The installer runs as root: keep the refusal of untested boards and the rollback on failure.

## Commands

```bash
cd /home/dev/.t3/projects/kohaku-fprintd-daemon
tests/run-fake-tests.sh
tests/test_doc_tags.sh
```

Tag check: `tests/test_doc_tags.sh` (`[doc:<id>]` tags, entries in `docs/CODE.md`).

Project record: `docs/project/` (state first). Handover summary from the earlier chat sessions: `.claude/handover.md` (local to this machine, excluded from Git; the repository wins where they disagree).
