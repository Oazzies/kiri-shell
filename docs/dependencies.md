# Dependencies

These are the pinned versions Kiri is developed and tested against. Upgrading any of them
is its own task with its own commit. Check the upstream changelog, re-run `scripts/check`,
`scripts/smoke` and `scripts/measure`, then update this table.

| Component | Pinned version | Installed build | Why it's pinned |
|---|---|---|---|
| Quickshell | 0.3.2 | `quickshell 0.3.2-1.2`, **local rebuild** against Qt 6.12.1 (see below) | The QML API changes between releases (ADR 0002) |
| labwc | 0.20.3 (wlroots 0.20.2) | `labwc 0.20.3-2.1` (cachyos-extra-v3) | Config options and protocols (ADR 0001) |
| uwsm | 0.27.3 | `uwsm 0.27.3-1` (extra) | Session integration (ADR 0003) |
| Qt | 6.12.1 | `qt6-base`/`qt6-declarative 6.12.1-1.1` | Runtime for Quickshell, and the QML tooling (`qmllint`, `qmlformat`, `qmltestrunner`) |
| shellcheck | 0.12.0 | `shellcheck 0.12.0-1` (extra; upgraded by a system update on 2026-12-07, which added SC2337) | Script lint rules can change between versions |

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

## Used but not pinned (Phase 1)

These are already installed. Kiri relies on their behaviour without depending on an exact
version. Breakage would show up in `scripts/check`, the smoke test or the real-session test.

| Package | Installed | What Kiri uses |
|---|---|---|
| libxml2 | 2.15.4-1.1 | `xmllint` in `scripts/check`, to validate the generated labwc XML and SVG files |
| systemd | (system) | `systemd-analyze verify` in `scripts/check`; the user units |
| xdg-desktop-portal | 1.22.1-2.1 | Reads `labwc-portals.conf` (portals.conf(5)) |
| xdg-desktop-portal-wlr | 0.8.4-1.1 | ScreenCast and Screenshot; reads `xdg-desktop-portal-wlr/labwc` |
| xdg-desktop-portal-gtk | 1.15.3-2.1 | Default portal backend (file chooser and the rest) |
| zenity | 4.2.2-1.2 | No longer used: the screen-share picker is Kiri's own since Phase 4e (`portals/kiri-share-picker`). It can stay installed; nothing needs it |
| polkit-kde-agent | 6.8.4-1.1 | `plasma-polkit-agent.service`, pulled in by `kiri-session.target` |
| kwallet-pam | 6.8.4-1.1 | `plasma-kwallet-pam.service`, pulled in by `kiri-session.target` |
| dolphin | 26.08.3-1.1 | Super+E |
| wtype | 0.4-2.2 | Sends keys into the headless session for `scripts/smoke` and `scripts/test-ui` |
| grim | 1.5.0-2.1 | Screenshots in `scripts/smoke --screenshot` and `scripts/test-ui` |
| python | 3.14.10-3 | `scripts/lib/png.py` and JSON parsing in `scripts/test-ui` (standard library only) |
| kate | 26.08.3-1.1 | Kate and KWrite: the apps `scripts/test-ui` drives (until Phase 9 also the dock's Code and Notes pins) |
| wlr-randr | 0.5.0-1.1 | `kiri-displays save` reads the screens with `wlr-randr --json` (Phase 9); `scripts/test-ui` swaps, unplugs and resizes the test outputs with it (required since Phase 9) |
| ghostty | 1.4.0-2.1 | The terminal (chosen with the owner, Phase 7): Super+Return and "Update now" (until Phase 9 also the dock's Terminal pin) |

## Used but not pinned (Phase 4b)

Quick settings and the volume pill talk to these system services. Each is optional: without
it, its part of quick settings hides and the shell logs one line (see `docs/design-notes.md`).

| Package | Installed | What Kiri uses |
|---|---|---|
| pipewire, wireplumber | 1.6.12-1, 0.5.19-1.1 | The sound output, through Quickshell's PipeWire service; `wpctl` for the volume keys (labwc) and in `scripts/test-ui` |
| networkmanager | 1.58.1-3 | The network tile and bar icon, through Quickshell's NetworkManager backend; `nmcli` in `scripts/test-ui` |
| bluez, bluez-utils | 5.88-1.1 | The Bluetooth tile; `bluetoothctl` in `scripts/test-ui` |
| power-profiles-daemon | 0.30-3 | The power profile switch. Found with `busctl` at start |
| upower | 1.91.5-1.1 | The battery in the footer, on machines with one |
| ddcutil | 3.0.2-1 | Monitor brightness over DDC/CI (`detect --brief`, `getvcp`/`setvcp 10`), without root on this system |
| wlsunset | 0.4.0-1.1 | The night light's schedule (`-s`, `-S`, `-t`) |

## Used but not pinned (Phase 4c)

| Package | Installed | What Kiri uses |
|---|---|---|
| wl-clipboard | 2.3.0-1.1 | `wl-paste --watch` to see each copy, `wl-copy` to put an entry back. Also in `scripts/test-ui` |
| cliphist | 0.7.0-2.1 | Stores the clipboard history (`store`, `list`, `decode`, `delete`, `wipe`, `-db-path`, `-max-items`) |
| pacman-contrib | 1.13.1-1.2 | `checkupdates`, which syncs a private copy of the package lists without root |
| fakeroot | 1.37.2-1.1 | Needed by `checkupdates` |
| cachy-update | 4.5.1-1 | `arch-update`, the default "Update now" command; its own notices are filed quietly |
| util-linux | 2.42.4-1.1 | `setsid -f`, which starts a command detached in the development session |

## Used but not pinned (Phase 7)

| Package | Installed | What Kiri uses |
|---|---|---|
| adw-gtk-theme | 6.5-1 | The GTK 3 and 4 theme Kiri's builds on (`/usr/share/themes/adw-gtk3`). Without it `scripts/install` leaves the GTK theme as it was (a theme whose import is missing leaves GTK apps unstyled, with see-through windows) and `scripts/check` skips its GTK load check |
| plasma-integration | 6.8.4-1.1 | Qt's `kde` platform theme in the Kiri session, so Qt and KDE apps read the Kiri colour scheme and icons |
| plasma-workspace | 6.8.4-1.1 | `plasma-apply-colorscheme` and `/usr/lib/plasma-changeicons`, which `scripts/install` uses to set the colour scheme and icon theme as Plasma's own settings do |
| kconfig | 6.32.0-1.1 | `kreadconfig6` and `kwriteconfig6`, which read and write `kdeglobals` and GTK's `settings.ini` |
| glib2 | 2.90.2-1.1 | `gsettings`, for the GTK and libadwaita settings |
| breeze-icons | 6.32.0-1.1 | The icons Kiri's icon theme doesn't draw (it inherits Breeze) |
| breeze-cursors | 6.8.4-1.1 | The pointer in the Kiri session |
| librsvg | 2:2.63.4-1.1 | `rsvg-convert` in `scripts/check`, which renders every generated icon, and at run time in `kiri-icons` (Phase 10), which renders app icons and initials to convert them. A package dependency since Phase 10 |
| python-gobject | 3.58.1-1 | Also `scripts/lib/gtk-css-check`, which loads the generated GTK themes in GTK 3 and 4 |

## Used but not pinned (Phase 9)

| Package | Installed | What Kiri uses |
|---|---|---|
| kanshi | not installed (1.9.0-1 in extra; its man pages read from the signed package) | Optional: applies the layout `kiri-displays save` writes (`kiri-displays.service`). The unit is skipped without it |
| wdisplays | not installed (1.3.0-1 in extra) | Optional: arranging the screens before saving the layout |

## Used but not pinned (Phase 10)

| Package | Installed | What Kiri uses |
|---|---|---|
| python | 3.14.10-3 | `kiri-icons` converts app icons with the standard library only (zlib, json, hashlib), at run time |

## Used by the tests only (Phase 4d)

| Package | Installed | What uses it |
|---|---|---|
| python-gobject | 3.58.1-1 | `scripts/lib/fake-tray-item`, the made-up tray app `scripts/test-ui` runs on the test session's bus. Without it the tray checks are skipped with a warning |
| python-pywayland | 0.4.19-1.1 | `scripts/lib/virtual-pointer`, the real right click behind `scripts/test-ui`'s dock-menu checks (Phase 4e). It reads `tests/protocols/wlr-virtual-pointer-unstable-v1.xml` and the core `/usr/share/wayland/wayland.xml` (package `wayland`). Without it the dock-menu checks are skipped with a warning |

## Vendored files

| File | Source | Licence | Why |
|---|---|---|---|
| `tests/protocols/wlr-virtual-pointer-unstable-v1.xml` | wlr-protocols, `unstable/wlr-virtual-pointer-unstable-v1.xml` on `master`, fetched 2026-12-07 (https://gitlab.freedesktop.org/wlroots/wlr-protocols) | MIT, in the file | No installed package ships it; `scripts/lib/virtual-pointer` builds its bindings from it |
