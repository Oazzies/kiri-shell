# Kiri

Kiri is a calm, flat Wayland desktop for CachyOS and Arch Linux. It has a top bar, a dock, a
large desktop clock, a launcher, quick settings and other popups, notifications, a lock
screen, and app themes that make KDE, GTK and Ghostty apps match it. The look is the warm
grey-beige palette in `design/`.

The shell is built with [Quickshell](https://quickshell.org) (QML) and runs on the
[labwc](https://labwc.github.io) stacking compositor (windows float and overlap), inside a
systemd user session started by [uwsm](https://github.com/Vladimir-csp/uwsm).

> Status: 0.1.0, the first release. It's in daily use on one machine (two monitors, NVIDIA).
> Expect rough edges; the known ones are in [docs/backlog.md](docs/backlog.md).

## Install

Read [docs/recovery.md](docs/recovery.md) first: it says how to log in to Kiri, how to get
back to your usual desktop from a text console, and what to do if the lock screen won't let
you in. Kiri doesn't replace your current desktop; it's one more entry on the login screen.

### As a package

```sh
cd packaging
makepkg -si          # builds kiri-shell from the v0.1.0 tag and installs it
kiri setup           # once per user: labwc config and Kiri's look in your apps
```

Then pick **Kiri** on the login screen. `kiri setup --dry-run` lists what it would change
first. `kiri reset` undoes the setup, putting your old app settings back; run it before
removing the package. After upgrading the package, run `kiri setup` again.

### From the repo, for one user

```sh
scripts/check               # every check must pass
scripts/install --dry-run   # lists what changes; nothing is written
scripts/install             # installs into ~/.config and ~/.local only
```

`scripts/uninstall` undoes it. The login screen entry, `session/kiri.desktop`, has to be
copied to `/usr/share/wayland-sessions/` by hand (with sudo) in this case.

Either way the install changes your apps' look in every session, your usual desktop
included: the KDE colour scheme and icons, the GTK theme, libadwaita's colour scheme, and
Ghostty's theme. The old values are recorded, and uninstalling puts them back.

## Requirements

Quickshell 0.3.2 (the shell is pinned to it), labwc, uwsm, PipeWire with WirePlumber, the
xdg-desktop-portal backends wlr and gtk, wl-clipboard and cliphist, and the fonts Noto Sans,
Montserrat and JetBrains Mono. Optional parts (network, Bluetooth, battery, brightness, night
light, the update check, the default apps, the app themes' tools) are listed in
[packaging/PKGBUILD](packaging/PKGBUILD) and [docs/dependencies.md](docs/dependencies.md).
Without one, the part that needs it is hidden.

## Configuration

Settings live in `~/.config/kiri-shell/config.json`, which is optional and applies live.
The keys are in [docs/config.md](docs/config.md).

## Development

Everything runs **nested**, as a labwc window inside your current desktop, or headless.
Your real session is never touched.

```sh
scripts/dev            # nested labwc + the shell from src/, hot reload on save
scripts/check          # formatting, lint, shellcheck, unit tests, install tests
scripts/smoke          # headless start-up smoke test
scripts/test-ui        # drives the shell headless and checks what it does
scripts/test-failures  # takes things away (sound, network, monitors, config) and checks it copes
scripts/measure        # start-up time, idle CPU and memory
```

Notes:

- Saving a `.qml` file reloads the shell. After editing a `.js` file, save any `.qml` file
  (backlog B-006).
- `scripts/dev` creates `src/.qmlls.ini`, so editors using `qmlls` resolve the `qs.*`
  imports.
- Debug logs: `QT_LOGGING_RULES="kiri.*.debug=true" scripts/dev`.

See [docs/roadmap.md](docs/roadmap.md) for the plan, [docs/adr/](docs/adr/) for the
decisions behind the stack, [docs/testing.md](docs/testing.md) for what each test covers and
[CHANGELOG.md](CHANGELOG.md) for what changed.

## Layout

| Path | What |
|---|---|
| `src/` | The shell. `shell.qml` is the entry point. There are folders per feature (`bar/`, `dock/`, …), `services/` (all system access), `components/`, `theme/` (design tokens) and `config/` (config schema). |
| `tests/` | Unit tests (Qt Quick Test, Python) and the install tests |
| `scripts/` | The dev loop, checks, tests, measurements, install and uninstall, the theme generators, and the `kiri` command |
| `labwc/` | The compositor config templates, filled from the tokens |
| `portals/` | The portal config and the screen-share picker |
| `systemd/` | The user units |
| `session/` | The login screen entry |
| `packaging/` | The PKGBUILD |
| `design/` | The visual spec, exported from the design tool |
| `docs/` | Roadmap, ADRs, config schema, testing, performance, recovery, design notes, backlog |

## Licence

Kiri is free software under the GNU General Public License, version 3 or (at your option)
any later version (`GPL-3.0-or-later`). The full text is in [LICENSE](LICENSE).
