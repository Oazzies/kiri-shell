# Changelog

Kiri follows [semantic versioning](https://semver.org). While the version starts with 0,
the config format, the install layout and the shell's behaviour may still change between
minor versions; every change to the config format comes with a migration (`docs/config.md`).

## 0.1.0 (unreleased)

The first release: everything the roadmap's phases built (`docs/roadmap.md`).

### Added

- **Session (Phase 1).** labwc started by uwsm as a systemd user session, with the shell as
  a user unit that restarts on failure. Windows-like keybinds, window snapping, tearing and
  adaptive sync left to labwc for games. A login screen entry, `Kiri`.
- **Shell core (Phase 2).** The top bar and the dock on every monitor: running apps, pinned
  apps, the clock, status icons.
- **Desktop (Phase 3).** The wallpaper, the sun and the large clock, drawn by the shell.
- **Popups and notifications (Phase 4).** The calendar, quick settings (sound, network,
  Bluetooth, power profile, brightness, night light), the clipboard history, the tray, the
  update check, the volume pill, notifications with automatic Do Not Disturb over
  fullscreen windows, and a screen-share picker for the portal.
- **Launcher (Phase 5).** App search with ranking and recently used apps, categories, and
  Restart and Shut down that ask twice.
- **Lock and idle (Phase 6).** A lock screen on ext-session-lock that stays locked if the
  shell crashes, idle dimming and locking that games and media hold off.
- **App theming (Phase 7).** KDE, GTK and Ghostty themes and an icon theme generated from
  the design tokens, applied by the install in every session and undone by uninstall.
- **Hardening and distribution (Phase 8).** A failure-mode test (`scripts/test-failures`),
  a pacman package (`packaging/PKGBUILD`) with a `kiri` command for the per-user setup, this
  changelog, and the GPL-3.0-or-later licence.

### Fixed in Phase 8

- With every monitor unplugged, the shell no longer draws a bar, dock and desktop on Qt's
  placeholder screen.
- An empty config file is read as no settings instead of logging a warning (editors that
  save by truncating first showed one on every save).
- Quickshell's warnings about tray icons that answer property reads with an error (Discord:
  about 1,800 lines a day) are no longer logged.

### Known issues

- Unplugging a monitor while the screen is locked can end the shell; the session stays
  locked and the shell comes back locked (backlog B-039).
- The rest are in `docs/backlog.md`.
