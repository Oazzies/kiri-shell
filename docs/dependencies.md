# Dependencies

These are the pinned versions Greige is developed and tested against. Upgrading any of them
is its own task with its own commit. Check the upstream changelog, re-run `scripts/check`,
`scripts/smoke` and `scripts/measure`, then update this table.

| Component | Pinned version | Installed build | Why it's pinned |
|---|---|---|---|
| Quickshell | 0.3.2 | `quickshell 0.3.2-1.2`, **local rebuild** against Qt 6.12.1 (see below) | The QML API changes between releases (ADR 0002) |
| labwc | 0.20.3 (wlroots 0.20.2) | `labwc 0.20.3-2.1` (cachyos-extra-v3) | Config options and protocols (ADR 0001) |
| uwsm | 0.27.3 | `uwsm 0.27.3-1` (extra) | Session integration (ADR 0003) |
| Qt | 6.12.1 | `qt6-base`/`qt6-declarative 6.12.1-1.1` | Runtime for Quickshell, and the QML tooling (`qmllint`, `qmlformat`, `qmltestrunner`) |
| shellcheck | 0.11.0 | `shellcheck 0.11.0-170` (extra) | Script lint rules can change between versions |

`scripts/dev` and `scripts/smoke` warn when the installed Quickshell isn't the pinned version.

## Quickshell local rebuild (2026-12-06)

Quickshell uses Qt's private APIs, so it must be built against the exact Qt version it runs
on. If it isn't, `qs` warns that it's "likely to cause crashes". The repo builds of 0.3.2 (Arch
`0.3.2-1`, CachyOS `0.3.2-1.1`) were made before Qt 6.12.1, and no rebuild was available. So
0.3.2 was rebuilt locally from Arch's PKGBUILD
(`gitlab.archlinux.org/archlinux/packaging/packages/quickshell`, commit `341378a`), with two
changes:

- `pkgrel=1.2`. This sorts above the installed `1.1`, so `pacman -Syu` doesn't put the
  mismatched build back. A real repo rebuild (`-2`, `-2.1`) still replaces it.
- `DISTRIBUTOR='Arch Linux PKGBUILD, local rebuild for Qt 6.12.1'`, so `qs --version` shows
  which build is installed. (Its "revision" field shows the PKGBUILD repo's commit, because the
  source was unpacked inside that clone.)

**When Qt updates again:** if the repos don't rebuild Quickshell at the same time, the
mismatch warning comes back. `scripts/smoke` then fails, because it tolerates no warnings.
To fix it:

1. Wait for a repo rebuild, or repeat the local rebuild: `makepkg --cleanbuild` in a fresh
   clone. It needs `cli11` and `vulkan-headers` installed.
2. Install the result with `pacman -U`. Installing is the owner's step.
3. Re-run the checks, the smoke test and the measurements.

To go back to the repo build, run `pacman -S cachyos-extra-v3/quickshell`.
The full package list, with reasons, is in [discovery.md](discovery.md) §5.
