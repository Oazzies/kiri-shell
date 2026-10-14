# Dependencies

These are the pinned versions Greige is developed and tested against. Upgrading any of them
is its own task with its own commit. Check the upstream changelog, re-run `scripts/check`,
`scripts/smoke` and `scripts/measure`, then update this table.

| Component | Pinned version | Source | Why it's pinned |
|---|---|---|---|
| Quickshell | 0.3.2 | Arch `extra` | The QML API changes between releases (ADR 0002) |
| labwc | 0.20.3 (wlroots 0.20) | `cachyos-extra-v3` | Config options and protocols (ADR 0001) |
| uwsm | 0.27.3 | Arch `extra` | Session integration (ADR 0003) |
| Qt | 6.12.1 | CachyOS | Runtime for Quickshell and the QML tooling |

The full package list, with reasons, is in [discovery.md](discovery.md) §5.
