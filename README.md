# Kiri

Kiri is a calm, flat Wayland desktop shell for CachyOS/Arch. It has a top bar, a dock, a
large desktop clock, a launcher, popups, notifications and a lock screen. The look is the
warm grey-beige palette in `design/`.

The shell is built with [Quickshell](https://quickshell.org) (QML) and runs on the
[labwc](https://labwc.github.io) stacking compositor, inside a systemd user session managed by
[uwsm](https://github.com/Vladimir-csp/uwsm).

> Status: early development (Phase 0). Not ready for daily use.

## Development

Everything runs **nested**, as a labwc window inside your current desktop. Your real session
is never touched.

```sh
scripts/dev      # nested labwc + the shell from src/, hot reload on save
scripts/check    # qmlformat, qmllint, shellcheck, unit tests
scripts/smoke    # headless start-up smoke test
scripts/measure  # idle CPU, memory and startup time
```

Notes:

- Saving a `.qml` file reloads the shell. After editing a `.js` file, save any `.qml` file
  (backlog B-006).
- `scripts/dev` creates `src/.qmlls.ini`, so editors using `qmlls` resolve the `qs.*`
  imports.
- Debug logs: `QT_LOGGING_RULES="kiri.*.debug=true" scripts/dev`.

See [docs/roadmap.md](docs/roadmap.md) for the plan and [docs/adr/](docs/adr/) for the
decisions behind the stack.

## Layout

| Path | What |
|---|---|
| `src/` | The shell. `shell.qml` is the entry point. There are folders per feature (`bar/`, `dock/`, …), `services/` (all system access), `components/`, `theme/` (design tokens) and `config/` (config schema). |
| `tests/` | Unit tests (Qt Quick Test) for pure logic |
| `scripts/` | The dev loop, checks, smoke test and measurements |
| `labwc/` | Compositor config used by the dev session and installed later |
| `systemd/` | User units (Phase 1) |
| `packaging/` | PKGBUILD (Phase 8) |
| `design/` | The visual spec, exported from the design tool |
| `docs/` | Roadmap, ADRs, config schema, testing, performance, design notes |

## Licence

Kiri is free software under the GNU General Public License, version 3 or (at your option)
any later version (`GPL-3.0-or-later`). The full text is in [LICENSE](LICENSE).
