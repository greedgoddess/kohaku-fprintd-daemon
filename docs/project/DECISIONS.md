# Decisions

Part of the project record; the map is `README.md`. Never delete or renumber; mark a replaced decision and point to its successor.

Decisions D1 to D4 predate this record; the owner's own words weren't preserved.

| No. | Date | Decision | Why | Who | Replaces |
| --- | --- | --- | --- | --- | --- |
| D1 | 2026-11-06 | Suspend-to-idle with S0ix is required; S3 deep sleep is unsupported (`ddc818b`, `docs/SUSPEND.md`) | After S3 the firmware leaves the MCU off until a full power-off | Owner, from hardware tests | Stop-on-suspend drop-in for S3 |
| D2 | 2026-11-13 | History of the public repositories rewritten to the account's no-reply identity; tags re-signed *(handover)* | Remove personal data from public history | Owner | — |
| D3 | 2026-11-13 | MIT licence without a copyright claim (`dc660a1`) | Much of the code is AI-written | Owner *(handover)* | MIT with a copyright line |
| D4 | 2026-11-13 | Installer refuses untested boards; `--allow-untested-board` overrides (`8826476`) | Only Kohaku is tested | Owner *(handover)* | No board check |
| D5 | 2026-11-29 | Add `--non-interactive` with distinct exit codes and install the release's `VERSION` file. Owner: "approve. this request came from me" | Unattended installs by configuration management | Owner | — |
| D6 | 2026-11-29 | Keep supporting the linked machine-repository thread, without putting information about that project into this repository. The owner's words name that project and are therefore not quoted here | Keep the public repository free of the private project's details | Owner | — |
| D7 | 2026-12-29 | Master thread and development sub-threads: the master thread designs, specifies, reviews and keeps the record; development runs in worktree sub-threads, one package each on `dev/<package>`. Passed on by the Broker on the owner's instruction (T3Code D-44, D-45); the owner's own words weren't relayed | New global roles | Owner | Single developer thread |
