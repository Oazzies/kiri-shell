# ADR 0004: where code, configuration and state live

- Status: accepted
- Date: 2026-12-06
- Amended: 2026-12-06 (Phase 1): install locations for a per-user install, and the generated
  labwc config. See "Amendment" below.

## Context

The shell has five kinds of data:

- code: QML/JS and assets;
- user settings;
- persistent state, such as notification history and clipboard history;
- caches;
- the compositor's config.

These have to work in three places:

- in the nested development session, run from the repo, without touching the owner's real
  config;
- in an install for one user, made by the install script;
- in a system package (a PKGBUILD) later.

The XDG Base Directory spec defines where each kind belongs.

## Decision

| What | Where | Written by |
|---|---|---|
| Shell code | the repo's `src/` in development; `/usr/share/kiri-shell/` when packaged; run with `qs -p <dir>` | the developer or the package |
| User settings | `$XDG_CONFIG_HOME/kiri-shell/config.json` (default `~/.config/kiri-shell/config.json`) | the user; the shell only reads it |
| Persistent state | `$XDG_STATE_HOME/kiri-shell/` (default `~/.local/state/kiri-shell/`) | the shell |
| Caches | `$XDG_CACHE_HOME/kiri-shell/` (default `~/.cache/kiri-shell/`) | the shell; safe to delete |
| labwc config | the repo's `labwc/`; installed to `$XDG_CONFIG_HOME/labwc/` | only the install script, when the owner asks for an install |
| systemd user units | the repo's `systemd/`; installed to `$XDG_CONFIG_HOME/systemd/user/` (later `/usr/lib/systemd/user/` when packaged) | the install script or the package |

There are two development overrides:

- **`KIRI_CONFIG_FILE`** points the shell at another config file, so a test config never
  touches `~/.config`.
- The nested dev session uses the repo's labwc config through `labwc -C ./labwc`.

The config rules are:

- The file has a `version` field.
- Defaults live in code. The shell runs with no file at all.
- Invalid values are logged with the key and the reason, then replaced by the default.
- Changing the format means writing a migration from the previous version. Old files are
  never broken.
- The schema is documented in [config.md](../config.md).

## Consequences

- Development never writes to `~/.config`, `~/.local/state` or `~/.cache`, except where a
  later phase's feature writes state there by design, through the shell's services.
- Packaging needs only a path change, since the code is location-independent. Quickshell
  resolves imports relative to the shell directory.
- The shell never writes to the user's config file, so a settings UI would be a separate,
  explicit decision.
- Quickshell's own per-instance runtime and log files stay where Quickshell puts them,
  under its runtime directory.

## Alternatives rejected

- **`~/.config/quickshell/kiri/` for code (Quickshell's `qs -c kiri` convention):** this
  mixes code with user config and doesn't fit a system package.
- **Settings inside the shell directory:** packaged files are read-only, and settings would be
  lost on upgrade.
- **One combined settings-and-state file:** state changes often and would make the user's
  config noisy and risky to edit.

## Amendment (Phase 1): the per-user install

The table above names the repo and a future package. Phase 1's `scripts/install` adds a third
case, an install for one user, with no root and no package:

| What | Installed to | Why |
|---|---|---|
| Shell code | `~/.local/share/kiri-shell/shell/`, a copy of the tracked files in `src/` | A snapshot, not the repo, so a half-edited file can't break the real session. `kiri-shell.service` runs `qs -p %h/.local/share/kiri-shell/shell`, so `XDG_DATA_HOME` must be the default; the script refuses otherwise. |
| labwc window theme | `~/.local/share/themes/Kiri/labwc/` | labwc looks for themes only in `$XDG_DATA_HOME/themes`, `~/.themes` and `/usr/share/themes`. |
| labwc config | `~/.config/labwc/`: `rc.xml`, `autostart`, `shutdown`, `environment` | As above. `autostart` and `shutdown` exist only in the installed config (ADR 0006). |
| Portal config | `~/.config/xdg-desktop-portal/labwc-portals.conf`, `~/.config/xdg-desktop-portal-wlr/labwc` | Read only when `XDG_CURRENT_DESKTOP` contains `labwc`. |
| systemd user units | `~/.config/systemd/user/` | As above. Nothing is enabled. |
| Install manifest | `~/.local/state/kiri-shell/install-manifest` | Lists every file written and every file backed up, so `scripts/uninstall` removes exactly that. |

There are two further changes:

- **The labwc config is generated.** labwc can't read QML, so the design values in `rc.xml`,
  `themerc` and the button SVGs come from `src/theme/Tokens.qml`. The repo keeps templates
  (`labwc/*.in`), and `scripts/gen-labwc` fills them in. The nested dev session uses the
  output in `.dev/labwc/` through `labwc -C` and `XDG_DATA_HOME`, instead of `labwc -C ./labwc`
  as written above.
- **An existing file is never overwritten silently.** A file the install would replace, and
  that an earlier install didn't write, is moved to `<name>.kiri-backup`, and uninstall
  restores it. The two directories Kiri owns entirely (the shell and the theme) are
  replaced only if an earlier install made them.
