# Recovery and the real-session test

> **Status: install, start, stop and the login-screen entry tested; the recovery steps for a
> frozen session are not, and neither are the lock screen's steps below on the real machine
> (only in headless test sessions).** Phase 6 (the lock screen and idle) is **not installed**
> until the owner has tried "If the lock screen won't let you in" and says go. These steps come from the man pages and from checks on this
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

With the `kiri-shell` package instead (Phase 8, [packaging/README.md](../packaging/README.md)),
`kiri setup` takes the place of `scripts/install` and `kiri reset` of `scripts/uninstall`;
everything below applies the same way.

The install starts nothing. It copies the files, then runs `systemctl --user daemon-reload`.
The labwc and portal files are read only by a labwc session, and no unit is enabled.

Since Phase 7 the install also changes how apps look **in Plasma too** (the owner's choice):
the KDE colour scheme and icon theme become Kiri's, GTK apps get the Kiri theme, and
Ghostty's `theme` line reads `Kiri`. The old values are kept in the manifest and
`scripts/uninstall` puts them back. To undo only the look by hand, in Plasma: System Settings
→ Colours & Themes → Colours → Breeze Dark, → Icons → Breeze Dark, → Application Style →
Configure GNOME/GTK Application Style → Breeze; and `theme = Catppuccin Mocha` in
`~/.config/ghostty/config`.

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

## If a saved display layout is wrong

The layout is saved by itself a few seconds after the screens are arranged (Phase 10b), or
with "Save display layout" (`kiri-displays save`), and kanshi applies it whenever the same
monitors are connected, in the Kiri session only. A wrong arrangement is saved the same
way. If it leaves a screen black, mirrored or off to one side:

1. **From the session, if one screen still works.** Open wdisplays (or a terminal and
   `wlr-randr`), arrange the screens again and save again; or drop every saved layout:

   ```sh
   ~/.local/share/kiri-shell/scripts/kiri-displays forget   # kiri displays forget with the package
   systemctl --user stop kiri-displays.service
   ```

   labwc keeps the screens as they are until the next login, which then uses its defaults.
2. **From a TTY** (Ctrl+Alt+F4, log in), if nothing on screen can be used:

   ```sh
   rm ~/.config/kanshi/config ~/.local/state/kiri-shell/kanshi-config.sha256 ~/.local/state/kiri-shell/displays.json
   uwsm stop
   ```

   Then log in to Kiri again from the login screen (Ctrl+Alt+F1). Without kanshi's config
   the unit doesn't start, and labwc places the screens side by side as it did before.

Plasma never runs kanshi and arranges its own screens, so it isn't affected.

## If the lock screen won't let you in

The lock screen (Phase 6) uses the ext-session-lock protocol: once the shell locks, labwc
shows nothing but the lock until the right password is typed, **even if the shell crashes**.
A crashed shell leaves the screens black but still locked; systemd restarts the shell within
a few seconds, and the new shell locks again by itself (it remembers the lock in
`~/.local/state/kiri-shell/state.json`). There's deliberately no command that unlocks without
the password. The password is checked by PAM's `login` service, the same check as a TTY
login.

**Tested in headless test sessions (2026-12-07, `scripts/test-relock`):** killing the shell
(`kill -9`) while locked left labwc running with every output black and locked; a new shell
locked again from the state file and the test password unlocked it; a lock remembered from
an earlier boot doesn't lock again. A reload while locked
never showed the screen unlocked: Quickshell 0.3.2 ends the shell then (backlog B-034), and
the next shell locks again. The installed shell doesn't reload on file changes, and
`scripts/install` restarts a running shell, which then locks again by itself. **Not yet tested on the real machine (the owner's part, before the
install):** switching to a TTY while locked, and the real password through the `login`
service. Try both in a nested session (`scripts/dev`, then Super+L) and then in a real Kiri
session, with these steps at hand.

1. **"Wrong password" though it's right, with more than one monitor.** The password field
   is on the main screen only (Phase 9). Typing on another screen's lock is passed on to it,
   except characters made with a dead key or Compose (such as é typed as ´ then e), which
   don't reach it. **Click the main screen** (the one with the clock) and type the
   password again.
2. **"Wrong password" though it's right.** Check Caps Lock. After **3 wrong tries within 15
   minutes, pam_faillock refuses every password, the right one too, for 10 minutes** (this
   machine's `/etc/security/faillock.conf` sets nothing, so these are its defaults). The same
   count applies to a TTY login and to `sudo`, so wait the 10 minutes rather than trying more.
3. **The screens are black, or the lock screen doesn't answer.** Wait ten seconds for systemd
   to restart the shell. If nothing comes back, press **Ctrl+Alt+F4**, log in at the text
   prompt and run:

   ```sh
   systemctl --user restart kiri-shell.service
   journalctl --user -u kiri-shell -b | grep kiri.lock   # what happened
   loginctl list-sessions                                # the TTY column: Kiri's VT
   ```

   Then go back to the Kiri session's VT (Ctrl+Alt+F3 if it was started from TTY 3; from the
   login screen, the number `loginctl list-sessions` shows) and type the password into the
   new lock screen.
4. **The password is never accepted** (the log says `PAM failed`, or keeps saying `unlock
   refused` after the 10 minutes). From the TTY, end the session; apps still open lose their
   unsaved work:

   ```sh
   uwsm stop
   ```

   Then log in again (Kiri or Plasma), and keep the `kiri.lock` log lines for the fix.
5. **The last resort**, as above: `loginctl terminate-user "$USER"` from a TTY.

None of this touches Plasma. Plasma's own lock screen is unrelated and keeps working.

