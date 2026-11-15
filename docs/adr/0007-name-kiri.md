# ADR 0007: the product is called Kiri

- Status: accepted (owner, 2026-12-07)
- Date: 2026-12-07

## Context

The repo was always `kiri-shell`, but the product was built under the design's working name,
"Greige", and that name reached the session entry, the systemd units, the config and state
folders, the log categories, the environment variables, the labwc theme and the docs. The
owner asked for the project's own name, everywhere, the colour scheme included.

## Decision

- **Shown to people:** "Kiri" (the login screen, the shell's own notifications, the docs).
- **Identifiers:** `kiri-shell` for files, folders and units (`kiri-shell.service`,
  `kiri-session.target`, `~/.config/kiri-shell/`, `~/.local/share/kiri-shell/`,
  `~/.local/state/kiri-shell/`, `$XDG_RUNTIME_DIR/kiri-shell/`); `kiri` for short names
  (log categories `kiri.*`, layer namespaces `kiri-*`, the login entry `kiri.desktop`, the
  labwc theme `Kiri`); `KIRI_` for environment variables.
- **Not renamed:** `design/*.dc.html` and `design/canvas.json`. They're the design's export,
  and their "Greige" strings are mock content (a window title, a terminal prompt); editing
  an export would make it drift from the design tool. Where the design says "Greige", it
  means Kiri (`docs/design-notes.md`).

## Consequences

- **No migration of user files.** The only install, the owner's, had an empty
  `~/.config/greige/` and no state file, so there was nothing to carry over; the shell reads
  only the new folders. Anyone with an old Greige install runs that version's
  `scripts/uninstall` before installing Kiri, which is how the owner's machine was switched.
- The login entry changed from `greige.desktop` to `kiri.desktop`: the old one is removed
  by hand, with sudo, like it was added (`docs/recovery.md`).
- Older ADRs and docs now use the new names; their decisions are unchanged.
