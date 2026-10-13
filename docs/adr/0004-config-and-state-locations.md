# ADR 0004: where code, configuration and state live

- Status: accepted
- Date: 2026-12-06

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
| Shell code | the repo's `src/` in development; `/usr/share/greige/` when packaged; run with `qs -p <dir>` | the developer or the package |
| User settings | `$XDG_CONFIG_HOME/greige/config.json` (default `~/.config/greige/config.json`) | the user; the shell only reads it |
| Persistent state | `$XDG_STATE_HOME/greige/` (default `~/.local/state/greige/`) | the shell |
| Caches | `$XDG_CACHE_HOME/greige/` (default `~/.cache/greige/`) | the shell; safe to delete |
| labwc config | the repo's `labwc/`; installed to `$XDG_CONFIG_HOME/labwc/` | only the install script, when the owner asks for an install |
| systemd user units | the repo's `systemd/`; installed to `$XDG_CONFIG_HOME/systemd/user/` (later `/usr/lib/systemd/user/` when packaged) | the install script or the package |

There are two development overrides:

- **`GREIGE_CONFIG_FILE`** points the shell at another config file, so a test config never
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

- **`~/.config/quickshell/greige/` for code (Quickshell's `qs -c greige` convention):** this
  mixes code with user config and doesn't fit a system package.
- **Settings inside the shell directory:** packaged files are read-only, and settings would be
  lost on upgrade.
- **One combined settings-and-state file:** state changes often and would make the user's
  config noisy and risky to edit.
