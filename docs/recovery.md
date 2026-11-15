# Recovery and the real-session test

> **Status: install, start, stop and the login-screen entry tested; the recovery steps for a
> frozen session are not.** These steps come from the man pages and from checks on this
> machine: uwsm 0.27.3, labwc 0.20.3, and the units `systemd-analyze verify`d. Lock-screen
> work (Phase 6) needs the recovery steps **tested** first (`CLAUDE.local.md`, hard rules).
>
> **First real session, 2026-12-07** (Phase 4e, before the dock-menu keys), about four
> minutes on the owner's machine:
>
> - Install, start from a TTY and `uwsm stop` worked. `uwsm stop` returns to the TTY prompt;
>   the owner didn't know the way back to the login screen from there and restarted the PC,
>   so "End a Kiri session" below now spells it out.
> - Bar, dock and desktop on both monitors (DP-2, DP-3). DDC/CI brightness on both,
>   NetworkManager, Bluetooth, the power profile (switched to Performance), the update check
>   (20 pending) and the tray (Discord, then Steam) all answered. Calendar, quick settings
>   and the tray opened and closed on both screens. Super taps reached the shell.
> - **Found:** apps launched from the dock ran inside `kiri-shell.service` (the log says
>   "launching steam", not "… through uwsm"): the shell didn't get `KIRI_APP_LAUNCHER` or
>   `KIRI_SESSION` from `labwc/environment`, though labwc did. A shell restart would take
>   those apps down with it, and Log out and Power off are hidden. Backlog B-025.
> - **Found:** Qt logs `WARN qt.qpa.services: Failed to register with host portal … Could not
>   register app ID` at start. Backlog B-026.
> - No sound output at start: the owner's earbuds weren't connected, so the dummy output was
>   the only one. Expected.
> - Not checked this time: Polkit, KWallet, portals, games, screen sharing, the frozen-session
>   steps.
>
> **First login from the login screen, 2026-12-07** (after the rename to Kiri):
>
> - Picking **Kiri** in Plasma Login Manager started labwc through uwsm, and the shell
>   came up on DP-2 and DP-3 with no restarts.
> - **B-025 fixed:** the systemd user environment has `KIRI_APP_LAUNCHER=uwsm`,
>   `KIRI_SESSION=uwsm` and `QS_CONFIG_PATH`. The shell logs "launching Alacritty through
>   uwsm", and the terminal runs in its own `app-labwc-Alacritty@….service`, not in
>   `kiri-shell.service`.
> - **Memory:** `kiri-shell.service` held 289 MiB (peak 334 MiB) two minutes in. The first
>   session's 14.9 GB peak was the apps running inside the shell's unit (B-025), not the
>   shell.
> - **CPU while the owner worked in a terminal:** 116 ms over 30 s (0.39 %). That matches
>   the nested 0.317 %, which is mostly the bar's network-speed text updating once a second.
> - Two warnings: B-026 (the Qt portal warning, as before), and "no sound output", because
>   no output device was connected.

A **TTY** (virtual terminal) is a text-only login on the same machine, reached with
Ctrl+Alt+F1…F6. It works even when no graphical session does, which is why every way back
starts there. On this machine Plasma's graphical session runs on VT 2.

## Ground rules

- **Kiri and Plasma never run at the same time.** They share one systemd user manager
  (ADR 0006). Log out of Plasma completely before starting Kiri.
- **Nothing here touches Plasma.** No Plasma file is edited, and nothing is added to the
  login screen. To go back to Plasma, end the Kiri session and log in as usual.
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

## Start a Kiri session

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
   uwsm start -D labwc -N Kiri -- labwc
   ```

   labwc starts, its `autostart` starts `kiri-session.target`, and the shell appears.

## Kiri on the login screen

Once Kiri is the everyday desktop, the login screen can offer it next to Plasma, so the TTY
steps above aren't needed. The entry is `session/kiri.desktop`; it runs the same
`uwsm start` command. Plasma Login Manager reads `/usr/share/wayland-sessions/` (where
`plasma.desktop` lives) and remembers the session picked last. The file belongs to no
package, so it's added and removed by hand, with the owner's sudo:

```sh
sudo install -m 0644 session/kiri.desktop /usr/share/wayland-sessions/kiri.desktop
sudo rm /usr/share/wayland-sessions/kiri.desktop    # to take it off again
```

`scripts/uninstall` doesn't remove it (it never writes outside `~/.config` and `~/.local`);
an entry left behind with Kiri uninstalled starts labwc without a shell, so remove it too.
Plasma's entry is never touched: pick it at the login screen to go back.

## End a Kiri session

1. In a terminal (Super+Return), run `uwsm stop`. labwc and the shell end, and you're back
   at the text prompt from step 2 above.
2. Type `exit` to log out of that prompt.
3. Press **Ctrl+Alt+F1** (or F2) for the graphical login screen, and log into Plasma as
   usual.

## What to check (the real-session test)

Record the results in this file, and the measurements in `docs/performance.md`.

- [ ] The bar appears on both monitors. `systemctl --user status kiri-shell` shows it
      active.
- [ ] `journalctl --user -u kiri-shell -b` has no `WARN` or `ERROR` lines.
- [ ] Window theme, keybinds and snapping, checked against `docs/testing.md`.
- [ ] Super taps reach the shell:
      `journalctl --user -u kiri-shell -b | grep kiri.launcher`.
- [ ] **Polkit:** `pkexec true` shows the KDE authentication dialog.
- [ ] **KWallet:** opening an app that stores a secret asks for the wallet password once.
      This is expected after a TTY login (ADR 0006).
- [ ] **Portals:** `busctl --user tree org.freedesktop.portal.Desktop` answers. A file picker
      from a Flatpak or browser opens. Screen sharing in a browser shows Kiri's "Share this
      screen?" card on each screen, and shares the one chosen. If no card appears,
      `journalctl --user -u xdg-desktop-portal-wlr -b | grep kiri-share-picker` says why.
- [ ] **Games on NVIDIA:**
  - [ ] A fullscreen game runs without stutter.
  - [ ] Adaptive sync shows in the monitor's on-screen display (refresh rate varies with
        the frame rate).
  - [ ] With vsync off in a game that asks for tearing, input lag is low and nothing breaks.
- [ ] Ending the session (below) returns to the login screen cleanly.

## End the Kiri session

From a terminal in the session (Super+Return opens one):

```sh
uwsm stop
```

This stops `graphical-session.target`, which takes the Kiri units with it, and then labwc.
Don't use labwc's own Exit action or kill labwc (ADR 0003).

## If something goes wrong

Work through these in order. Each step is less gentle than the one before.

1. **The shell misbehaves, but labwc works.** Open a terminal (Super+Return) and run:

   ```sh
   systemctl --user stop kiri-shell.service
   journalctl --user -u kiri-shell -b    # what went wrong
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
3. **Remove Kiri completely.** From any TTY or from Plasma:

   ```sh
   cd /path/to/the/kiri-shell/repo
   scripts/uninstall
   ```

   This removes every installed file listed in `~/.local/state/kiri-shell/install-manifest`,
   restores backups, and reloads the user manager. Your `~/.config/kiri-shell/config.json`, if
   you made one, is kept.
4. **The last resort.** Ends every process of your user, Plasma's included, and returns to
   the login screen. Run it from a TTY:

   ```sh
   loginctl terminate-user "$USER"
   ```

Plasma is never affected by any of these steps. Logging into Plasma from the login screen
works as before.
