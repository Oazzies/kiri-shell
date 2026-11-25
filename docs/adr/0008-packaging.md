# ADR 0008: the kiri-shell package and `kiri setup`

- Status: accepted (Phase 8 plan, approved 2026-12-07)
- Date: 2026-12-07

## Context

The roadmap's Phase 8 asks for a PKGBUILD. Until then Kiri installed per user only
(`scripts/install`, ADR 0004): the shell, units, themes and labwc config all went under the
user's home, recorded in a manifest so `scripts/uninstall` could undo it.

A pacman package installs under `/usr` and can't write to a user's home. But part of Kiri
is per-user by nature:

- labwc reads its config (`rc.xml`, `autostart`, `environment`) from `~/.config/labwc`;
- the portal config Kiri needs has to win over labwc's own
  `/usr/share/xdg-desktop-portal/labwc-portals.conf`, which belongs to the labwc package;
- the app appearance settings (Phase 7: KDE colour scheme and icons, GTK, libadwaita,
  Ghostty) are each user's, and uninstall must put the old values back.

The owner chose (2026-12-07): **the system files in the package, plus a `kiri` command for
the per-user half**, built and checked but not installed on this machine in Phase 8.

## Decision

- The package (`packaging/PKGBUILD`, laid out by `scripts/package-layout`) holds what's the
  same for every user:
  - `/usr/share/kiri-shell/`: the shell (`src/`), the labwc and portal templates, the install
    scripts and generators, and `VERSION`. It mirrors the repo, so the scripts run there
    unchanged.
  - `/usr/share/themes/Kiri`, `/usr/share/icons/Kiri`, `/usr/share/color-schemes/Kiri.colors`
    and `/usr/share/ghostty/themes/Kiri`, generated from the tokens at build time.
  - `/usr/lib/systemd/user/kiri-session.target` and `kiri-shell.service`, with the shell
    started from `/usr/share/kiri-shell/src`. As in ADR 0006, nothing enables them; the
    session's `autostart` starts the target.
  - `/usr/share/wayland-sessions/kiri.desktop` and `/usr/bin/kiri`.
- `kiri setup` runs `scripts/install --packaged`: it writes only labwc's and the portals'
  config (pointing at the package's shell and share picker) and the app settings, with the
  same manifest. Over a per-user install it removes that install's own copies, so the
  package's take over, and keeps the settings record. `kiri reset` is `scripts/uninstall`.
- Version 0.1.0, semantic versioning (`CHANGELOG.md`). Licence GPL-3.0-or-later.
- The PKGBUILD builds from the git tag `v$pkgver` on GitHub.

## Consequences

- One manifest format serves both ways of installing, and either undoes the other.
- After a package upgrade each user runs `kiri setup` again, since the per-user labwc
  config is generated from the tokens. The package's install message says so.
- `kiri reset` must run before the package is removed; afterwards the scripts are gone. The
  package's remove message says so.
- Installing the package over a hand-made `/usr/share/wayland-sessions/kiri.desktop` (this
  machine has one, identical to the package's) needs
  `pacman -U --overwrite /usr/share/wayland-sessions/kiri.desktop`.
- The package depends on Quickshell `>= 0.3.2, < 0.3.3`, as ADR 0002 pins it. A Quickshell
  upgrade is its own task, which moves the pin.
