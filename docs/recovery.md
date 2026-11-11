# Recovery and the real-session test

> **Status: written, not yet tested.** These steps come from the man pages and from checks on
> this machine: uwsm 0.27.3, labwc 0.20.3, and the units `systemd-analyze verify`d. Nobody
> has run them end to end yet. The first real-session test, with the owner's go, runs them,
> and this note is updated with what happened. Lock-screen work (Phase 6) needs them
> **tested** first (`CLAUDE.local.md`, hard rules).

A **TTY** (virtual terminal) is a text-only login on the same machine, reached with
Ctrl+Alt+F1…F6. It works even when no graphical session does, which is why every way back
starts there. On this machine Plasma's graphical session runs on VT 2.

## Ground rules

- **Greige and Plasma never run at the same time.** They share one systemd user manager
  (ADR 0006). Log out of Plasma completely before starting Greige.
- **Nothing here touches Plasma.** No Plasma file is edited, and nothing is added to the
  login screen. To go back to Plasma, end the Greige session and log in as usual.
- **Everything installed can be removed** with `scripts/uninstall`, which also restores any
  file the install backed up.

## Install

From the repo, in Plasma, with everything committed:

```sh
scripts/check
scripts/install --dry-run   # read the list: only ~/.config and ~/.local paths
scripts/install
```

The install starts nothing. It copies the files, then runs `systemctl --user daemon-reload`.
Plasma ignores all of it: the labwc and portal files are read only by a labwc session, and no
unit is enabled.

## Start a Greige session

1. Save your work and **log out of Plasma** (not lock, not switch user).
2. At the login screen, press **Ctrl+Alt+F3** and log in at the text prompt.
3. Check that nothing graphical is still running:

   ```sh
   uwsm check may-start -v 3 && echo "ok to start"
   ```

   It must print `ok to start`. If it says a compositor or `graphical-session*` targets are
   already active, Plasma hasn't fully exited. Wait a few seconds and run it again, or go back
   to the login screen and log out properly. (`3` is the VT number from step 2.)
4. Start labwc as a systemd session:

   ```sh
   uwsm start -D labwc -N Greige -- labwc
   ```

   labwc starts, its `autostart` starts `greige-session.target`, and the shell appears.

## What to check (the real-session test)

Record the results in this file, and the measurements in `docs/performance.md`.

- [ ] The bar appears on both monitors. `systemctl --user status greige-shell` shows it
      active.
- [ ] `journalctl --user -u greige-shell -b` has no `WARN` or `ERROR` lines.
- [ ] Window theme, keybinds and snapping, checked against `docs/testing.md`.
- [ ] Super taps reach the shell:
      `journalctl --user -u greige-shell -b | grep greige.launcher`.
- [ ] **Polkit:** `pkexec true` shows the KDE authentication dialog.
- [ ] **KWallet:** opening an app that stores a secret asks for the wallet password once.
      This is expected after a TTY login (ADR 0006).
- [ ] **Portals:** `busctl --user tree org.freedesktop.portal.Desktop` answers. A file picker
      from a Flatpak or browser opens. Screen sharing in a browser shows Greige's "Share this
      screen?" card on each screen, and shares the one chosen. If no card appears,
      `journalctl --user -u xdg-desktop-portal-wlr -b | grep greige-share-picker` says why.
- [ ] **Games on NVIDIA:**
  - [ ] A fullscreen game runs without stutter.
  - [ ] Adaptive sync shows in the monitor's on-screen display (refresh rate varies with
        the frame rate).
  - [ ] With vsync off in a game that asks for tearing, input lag is low and nothing breaks.
- [ ] Ending the session (below) returns to the login screen cleanly.

## End the Greige session

From a terminal in the session (Super+Return opens one):

```sh
uwsm stop
```

This stops `graphical-session.target`, which takes the Greige units with it, and then labwc.
Don't use labwc's own Exit action or kill labwc (ADR 0003).

## If something goes wrong

Work through these in order. Each step is less gentle than the one before.

1. **The shell misbehaves, but labwc works.** Open a terminal (Super+Return) and run:

   ```sh
   systemctl --user stop greige-shell.service
   journalctl --user -u greige-shell -b    # what went wrong
   ```

   Windows keep working without the shell. `uwsm stop` then ends the session.
2. **The screen is unusable or frozen.** Press **Ctrl+Alt+F4**, log in at the text prompt
   and run:

   ```sh
   uwsm stop
   ```

   If that hangs or fails, stop the graphical session directly:

   ```sh
   systemctl --user stop graphical-session.target
   ```

   Then go back to the login screen with **Ctrl+Alt+F1** (or F2).
3. **Remove Greige completely.** From any TTY or from Plasma:

   ```sh
   cd /path/to/the/greige/repo
   scripts/uninstall
   ```

   This removes every installed file listed in `~/.local/state/greige/install-manifest`,
   restores backups, and reloads the user manager. Your `~/.config/greige/config.json`, if
   you made one, is kept.
4. **The last resort.** Ends every process of your user, Plasma's included, and returns to
   the login screen. Run it from a TTY:

   ```sh
   loginctl terminate-user "$USER"
   ```

Plasma is never affected by any of these steps. Logging into Plasma from the login screen
works as before.
