# Dependencies

These are the pinned versions Greige is developed and tested against. Upgrading any of them
is its own task with its own commit. Check the upstream changelog, re-run `scripts/check`,
`scripts/smoke` and `scripts/measure`, then update this table.

| Component | Pinned version | Installed build | Why it's pinned |
|---|---|---|---|
| Quickshell | 0.3.2 | `quickshell 0.3.2-1.1` (cachyos-extra-v3) | The QML API changes between releases (ADR 0002). See B-005: this build was made against Qt 6.12.0. |
| labwc | 0.20.3 (wlroots 0.20.2) | `labwc 0.20.3-2.1` (cachyos-extra-v3) | Config options and protocols (ADR 0001) |
| uwsm | 0.27.3 | `uwsm 0.27.3-1` (extra) | Session integration (ADR 0003) |
| Qt | 6.12.1 | `qt6-base`/`qt6-declarative 6.12.1-1.1` | Runtime for Quickshell, and the QML tooling (`qmllint`, `qmlformat`, `qmltestrunner`) |
| shellcheck | 0.11.0 | `shellcheck 0.11.0-170` (extra) | Script lint rules can change between versions |

`scripts/dev` and `scripts/smoke` warn when the installed Quickshell isn't the pinned version.
The full package list, with reasons, is in [discovery.md](discovery.md) §5.
