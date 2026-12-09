# Testing

Automated UI testing of a desktop shell is costly and fragile, so the safety net has four
layers:

1. **Unit tests** (Qt Quick Test, `qmltestrunner`) for pure logic in `tests/qml/`. Quickshell
   types can't be loaded there (ADR 0002), so the logic worth testing lives in plain JS/QML
   modules.
2. **Static checks**: `scripts/check` runs these, and the pre-commit hook runs it:
   - `qmlformat`, `qmllint` and `shellcheck` at zero warnings;
   - the labwc templates: `scripts/gen-labwc` into a temp folder, then `xmllint` on every
     generated XML and SVG file;
   - `systemd-analyze verify` on the unit files (any output fails);
   - `tests/install/test-install.sh`, which runs install and uninstall against a throwaway
     `HOME`: dry run, backup and restore of a user's file, a repeat install, refusing a
     foreign folder, a clean uninstall that keeps the user's `config.json`;
   - the unit tests, and the Python ones for the theme generator, `kiri-displays` and
     `kiri-icons` (`tests/icons/`: a logo on a plate and one in two colours are cut out of
     ink, a gradient stays whole, a see-through seam doesn't stop the cut, a glow is
     dropped, a rim isn't cut, a distinctive outline is kept, a plain disc, artwork and an
     unreadable file get initials in the container for the app's kind, the largest
     drawing of an icon is used, the cache is reused, renewed and shared by eight runs at
     once, bad requests are answered, and `check` tells when it can't work).
3. **Smoke test**: `scripts/smoke` starts a headless labwc with 2 virtual outputs on a
   private D-Bus bus, launches the shell with no user config and without the KDE platform
   theme (as `kiri-shell.service` starts it), and checks that:
   - the shell is alive;
   - there's one bar and one dock, on the main screen, and one desktop per output;
   - the shell owns `org.freedesktop.Notifications` on the session's bus (the bus reports
     the owning process);
   - `qs ipc call launcher toggle`, the Super key's command, reaches the shell;
   - a Super tap, sent with `wtype`, reaches it exactly once through labwc's keybind, and
     Super+Left doesn't;
   - the log has no `WARN`/`ERROR`/`FATAL` lines, apart from the exact strings in
     `scripts/lib/known-warnings`, each of which has a backlog ID;
   - labwc and the shell shut down cleanly;
   - the host's systemd user environment is unchanged.

   `--screenshot FILE` also saves a PNG with grim.

   **UI test**: `scripts/test-ui` goes further than start-up. In a headless session with 2
   outputs, it drives the shell and checks what happens:
   - the main screen: the leftmost is main (labwc puts HEADLESS-2 there), and when the two
     swap places the bar and dock move to HEADLESS-1, which the rest of the test uses. The
     other screen shows nothing but the wallpaper colour (every pixel checked), also while
     a window is fullscreen and while locked;
   - the desktop draws the sun and the clock where the layout rule puts them (worked out
     again in the test from the tokens), and follows `desktop.sun.color` and
     `desktop.sun.visible` in the config file live;
   - the dock's click flow on KWrite, pinned first: start, minimise, bring back;
   - the window keybinds: Super+arrows through halves and quarters, maximise, un-maximise
     back to the quarter, minimise, and the dock bringing a minimised window back;
     Super+Shift+Left/Right through the thirds (Phase 11a), and a title-bar drag with Ctrl
     pressed mid-drag snapping into the middle third (`scripts/lib/virtual-pointer`'s drag
     prints when it's under way, so Ctrl goes down after the press);
   - a fullscreen window covers the bar and dock, and both come back afterwards. The
     desktop under it pauses its clock's roll, seen in the desktop's own debug log lines
     (the test turns on `kiri.desktop.debug`), and it resumes afterwards;
   - show desktop minimises KWrite and Kate and brings back the same windows, with Kate
     focused again;
   - Alt+Tab switches windows;
   - notifications: `notify-send`, on the session's private bus, reaches the shell's server
     and shows a toast on the main screen, its border where the design puts it
     (16 px from the right, 12 px under the bar). The toast leaves after its time and the
     notification stays in the history. At most 3 toasts show at once. A replaced
     notification (`notify-send -r`) toasts again without a second history entry. A card's
     button runs the sender's action (notify-send prints it) and closes the notification.
     Do Not Disturb lets only a critical notification toast. A fullscreen window holds a new
     notification with no toast, and it shows when fullscreen ends, unless Do Not Disturb
     is on;
   - the calendar: with the history empty, its card's border sits centred under the clock,
     14 px under the bar. The clock hook opens it on the main screen. Ctrl+Q sent while it's open
     doesn't reach KWrite, which proves the popup holds the keyboard. Escape closes it, and
     Ctrl+Q then quits KWrite, which proves the keyboard went back. Super+Escape (labwc's
     keybind), a second clock click and a window going fullscreen each close it;
   - hot-plug: `wlr-randr` switching the main output off closes the calendar open on it and
     moves the bar and dock to the other output, which becomes main; switched on again at
     the left, it takes them back and the other output is plain again;
   - the desktop's layout at 1920×1080, 2560×1440 and 3840×2160 at scale 1.45: the sun's
     edges within 1 px of the design's numbers scaled (measured halfway between the sun and
     wallpaper colours, since a fractional scale softens edges), and the clock centred on
     the sun inside its line-height block. The centre allows 5 % of the font size, because
     the ink is off the advance centre by up to 0.04 em, depending on the digits;
   - the lock screen and idle (Phase 6), with a made-up password through a PAM file in the
     run's own folder: `pam_exec` runs `scripts/lib/fake-password`, anything else falls
     through to `pam_deny`, which fails the way a wrong password does with the real `login`
     service. Super+L over an open popup, the lock covering the dock, a wrong then a right
     password, the state file; the other output's lock shows only the wallpaper, and the
     password, typed after a click on that output, still unlocks (its surface passes the
     keys on, `lock/KeyRelay.qml`); then idle with 1 s and 3 s timeouts: dim, a key
     brightens, a fullscreen window holds idle off, then the lock;
   - Dusk: the switch recolours the bar at once, back too, and asks `kiri-appearance` to
     switch the apps (here `scripts/lib/fake-appearance`, which only records it); a failed
     switch shows a toast; the state file keeps the choice;
   - pins: the dock starts empty, pinning and unpinning through the test hooks, the state
     file, and the pins coming back after a reload;
   - the app icon style switch (Phase 10b): the apps' own icons show in colour, the state
     file keeps the choice with the config's style, and a change to config `icons.style`
     takes over from it;
   - the display layout (Phase 10b), through `scripts/lib/fake-displays`, which only records:
     the swap at start-up isn't saved, moving a screen saves it by itself, a failed save
     shows one toast (not two), a real wdisplays window holds saving off until it closes
     and then it's saved once, and a screen plugged out and in isn't saved;
   - app icons (Phase 10): Kate's icon, pinned, is converted by the repo's `kiri-icons` into
     `.dev/icon-cache` (dev and test runs never touch `~/.cache`); the dock draws only mixes
     of the panel and ink (a colourful icon would fail); `icons.apps` in the config switches
     Kate to its initials live and back, and the dock's pixels change and come back (the
     generic glyph a missing image falls back to wouldn't change); Dusk swaps the file to
     Dusk ink, making Kate's again after the test deletes it, and back; the tray app's theme
     icon (by name, `image://icon/kate`) is converted, not initials;
   - Phase 11a: a dock menu closes on a click outside, on another tile and on its own
     tile, and right-clicking another tile opens that one's menu at its tile; the
     desktop's right-click menu and its entries; the bar's metrics (CPU, RAM, GPU, Disk)
     from the stats service; ⋮ opening quick settings with the tray grid and the tray's
     menus there; the launcher opening with the first app highlighted, the arrows moving
     at once while typing still searches, and the user's session menu arming Log out,
     which Escape lets go;
   - the log stays free of warnings.

   **Relock test**: `scripts/test-relock` checks the crash safety `recovery.md` relies on.
   In a headless session with 1 output it locks, kills the shell with SIGKILL, and checks
   that labwc keeps the output black and locked, that a new shell (started as systemd would)
   locks again from the state file, and that the test password unlocks it. Then a soft
   reload while locked: the screen must never show unlocked (in Quickshell 0.3.2 the reload
   ends the shell, B-034, and a new one locks again). Before that, a minimal second
   Quickshell config holds the lock, and Kiri's lock must be given up after its timeout with
   a toast; after it, a state file locked in an earlier boot must not lock a new shell. labwc
   ends a session whose startup command ends, so the test pauses that command while the
   shell is dead.

   A headless session has no pointer, so clicks go through dev-only IPC hooks
   (`src/dev/TestIpc.qml`, loaded only with `KIRI_DEV_TEST=1`). They call the same service
   functions a click calls, so only the pointer delivery itself is left to the manual
   checks. Keys are real key events from `wtype`. The first key `wtype` sends after the
   keyboard moves to another surface can be lost, so the test sends a throwaway Shift first,
   in the same `wtype` call. Window frames and the bar and dock are
   found in `grim` screenshots by colour (`scripts/lib/png.py`). Large screenshots are taken
   as PPM, which `png.py` reads without decoding. The apps run with their
   own config folders under `.dev/test-ui-home/`, never the user's.
   **Failure-mode test**: `scripts/test-failures` (Phase 8) takes away what a desktop can
   lose and checks that the shell stays up, hides what depends on it, logs one warning, and
   recovers. It runs in a headless session with 2 outputs, its own **empty system bus** (no
   NetworkManager, Bluetooth, UPower or power-profiles-daemon) and its own **PipeWire** with
   one made-up output, so the machine's sound and system services are never touched:
   - the network, Bluetooth and power-profile tiles are hidden, and there's no battery;
   - PipeWire killed and started again, twice: the volume controls hide, then return, with
     at most one warning each time;
   - a config file that isn't JSON, one with wrong types (one line per bad key), a folder in
     its place, an empty one (no settings, no warning), then a good one, all while running;
   - a state file that isn't JSON, read again by a reload;
   - the main output unplugged with quick settings open on it, then every output: nothing
     is drawn on Qt's placeholder screen, Super has nowhere to open the launcher, and
     plugging the outputs back gives the main screen its bar and dock, and each output its
     desktop;
   - an output unplugged and plugged in again while locked: the lock stays, the new output
     shows it, and the test password unlocks. With Qt's threaded render loop the unplug
     sometimes ends the shell (backlog B-039); the test then reports a known failure, which
     doesn't fail the run, and the lock checks after it don't run;
   - no icon converter (the session's `KIRI_ICONS` names a file that isn't there): one
     warning, the dock shows the apps' own colourful icons, and another app adds no
     warning; then the converter is put there, and within the shell's first check (60 s)
     it says so and the dock turns to ink;
   - the log has no warnings beyond the ones the test provokes.

   **Game test**: `scripts/test-games` checks games in a headless session set up like the
   owner's screens: a 4K screen at 150 % (the main one) and a 1440p screen beside it. The
   game is a stand-in, `tests/games/wingame.c`, built as a Windows program with `winegcc`
   (clang and Wine's import libraries, no MinGW) and run by Proton's Wine when Steam has one,
   as an X11 window through Xwayland, the way Steam runs games. It logs what a game sees:
   the monitors, whether it's the foreground window, and its keys and raw input (what games
   read for movement). `scripts/lib/x11-state` reads what labwc's X11 window manager says
   about it. Checked (details in `gaming.md`):
   - a fullscreen game: fullscreen and focused, covers the bar and dock, leaves the other
     screen plain, gets keys and raw input; the metrics stop, idle is held off, and a
     notification is held without taking the keyboard, shown when the game quits; Alt+Tab
     out and back, and minimising it from the dock and back, leave it fullscreen with the
     keyboard;
   - a windowed game: focused, the bar stays, Super+Up and Super+Down maximise and restore;
   - a game switching from windowed to fullscreen (as DXGI does): fullscreen and covered;
   - a game with a splash window: the known problem B-056, reported as KNOWN;
   - the same game in gamescope, the workaround: fullscreen, covered, keys and raw input;
   - the log stays free of warnings.
   The Wine prefix and the built game stay in `.dev/games/` between runs; only that
   prefix's `wineserver` is ever stopped, never a game Steam runs.

   **Everything at once**: `scripts/test-all` runs `check`, `smoke`, `test-ui`,
   `test-failures`, `test-relock`, `test-games` and `doctor` in turn, each step's output in
   `.dev/test-all/STEP.log`, and ends with one line per step (passed or FAILED, how long,
   and known problems). It goes on after a failure, so one run shows everything. Run it at
   the end of each step; `scripts/test-all games doctor` runs only those.

   **The running session**: `scripts/doctor` checks the owner's real session, read only:
   labwc under uwsm, the shell (and whether systemd ever restarted it), kanshi, the
   notification service and no second notification daemon, the portals, a polkit agent,
   the clipboard recorder, failed user services, the shell's warnings since it started, the
   installed shell against `src/`, KDE Plasma's login entry (the fallback), the screens (a
   layout starting at 0,0), and what games need (NVIDIA mode setting, Xwayland, Vulkan,
   GameMode, gamescope, Proton, `vm.max_map_count`, the open-file limit). Without a Kiri
   session it says so and passes.
4. **Manual checks** in the nested session (`scripts/dev`), using the checklists below. For
   visual changes, add a `grim` screenshot next to the design frame.

## Manual checklists

Each surface gets a checklist when it's built. Each checklist covers:

- the main flow;
- leaving the surface (Escape, a click outside, focus loss);
- the fail-soft cases that apply.

### Top bar (Phase 0: empty bar)

Run `scripts/dev --outputs 2` and check:

- [ ] A bar appears on each nested output, full width, at the top.
- [ ] Its height is 26 px: 25 px of `Tokens.panel` (`#DCD6C4`) and a 1 px
      `Tokens.border` (`#B8B19C`) bottom line. Check with
      `scripts/smoke --outputs 1 --screenshot .dev/bar.png` and sample rows 0–25.
- [ ] Maximised windows start below the bar (exclusive zone).
- [ ] Clicking the bar doesn't take keyboard focus from the focused window.
- [ ] A fullscreen window covers the bar (labwc hides the top layer under fullscreen).
- [ ] Saving a `.qml` file reloads the shell (hot reload). For `.js` files see backlog B-006.

### Window frame (Phase 1)

Run `scripts/dev` and open a Qt app (`kwrite`, `dolphin`). GTK apps draw their own title bars,
so they don't show the theme (`discovery.md` §7).

- [ ] The title bar is 38 px of `Tokens.panel` (`#DCD6C4`), with a 1 px `Tokens.borderStrong`
      (`#8E8873`) frame. The top corners are rounded 10 px. The bottom corners are square
      (labwc limit).
- [ ] The title is centred, 10 pt Noto Sans semibold (13.3 px, the closest labwc allows to
      the design's 13 px), in `Tokens.text`.
- [ ] Minimise, maximise and close are 20 px `Tokens.ink` circles, 8 px apart, 12 px from the
      right edge, with `Tokens.panel` glyphs.
- [ ] Hovering close turns it `Tokens.dangerFill` (`#C23A30`). Minimise and maximise turn
      `Tokens.inkSoft`.
- [ ] A maximised window shows the restore glyph (the chevron pointing down).
- [ ] An unfocused window's title is `Tokens.inkSoft` and its buttons `Tokens.borderStrong`.
- [ ] No shadows anywhere.

### Keybinds and snapping (Phase 1)

In `scripts/dev`, with two or three windows open:

- [ ] Alt+Tab shows the switcher (popup colours, previewed window outlined) and cycles in
      focus order. Alt+Shift+Tab goes back.
- [ ] Super+Left and Super+Right snap to a half.
- [ ] Super+Up and Super+Down step a snapped window through bottom quarter, half and top
      quarter, each undoing the other. Past the top, Super+Up maximises. Past the bottom,
      Super+Down minimises. Super+Down on a maximised window restores it.
- [ ] Super+D shows the desktop. Pressing it again, or the bar's show-desktop button, brings
      the windows back (one shared state, since Phase 2).
- [ ] Super+E opens Dolphin. Super+Return opens a terminal. Alt+F4 closes the window.
- [ ] Dragging a window to a screen edge shows the snap outline (2 px `Tokens.ink`, no fill)
      and snaps on release. Dragging to the top edge maximises.
- [ ] Tapping Super on its own logs `kiri.launcher: toggle requested` in the dev terminal.
      Super+Left (or any other Super combination) doesn't, nor does Super+click or Super+drag
      on a window. Known limitation: Super+scroll, or Super+click on the desktop or bar, does
      (`discovery.md` §7, backlog B-012).
- [ ] A picture-in-picture video from Firefox ("Picture-in-Picture") or Chromium ("Picture in
      picture") stays on top and isn't in Alt+Tab.

### Install and the real session (Phase 1)

- [ ] `scripts/install --dry-run` lists only paths under `~/.config` and `~/.local`.
- [ ] The real-session checklist in `docs/recovery.md`, only with the owner's go.

### Controls (Phase 2)

Run `scripts/dev --gallery` and compare the gallery with `design/Controls.dc.html` and the
slider in `design/Popups.dc.html`:

- [ ] Buttons: primary (`ink` fill, `popup` text), secondary (outlined), plain, danger (`dangerFill`
      `#C23A30`, `onDanger` text), disabled (outlined, `borderStrong` text). 36 px high, 16 px
      padding, 500 weight.
- [ ] Hovering a secondary or plain button tints it within 120 ms. Over any enabled button
      the pointer becomes a hand.
- [ ] Tab moves focus through the controls. The focused one shows a 2 px ring, 1 px out.
      Enter and Space press a focused button.
- [ ] The segmented control's cells are equal width. Left and Right move the selection.
- [ ] The toggle's knob slides in 160 ms. The disabled toggle is at half opacity and doesn't
      react.
- [ ] The slider follows a drag and the arrow keys (5 % a step).
- [ ] The icon button's tooltip appears after about 500 ms of hovering, below it, and fades
      in. Moving away hides it.
- [ ] "Open menu" opens the menu under the pointer. Up and Down move the highlight, Enter
      chooses (the dev terminal logs `gallery: menu chose N`), Escape closes. A click
      outside closes it too.
- [ ] Every icon matches `design/Icons.dc.html`: shapes, the dashed settings ring, round
      caps.

### Top bar (Phase 2: clock and status area)

Run `scripts/dev --outputs 2` and check against `design/Main.dc.html`:

- [ ] The clock is centred, `HH:mm` in 15 px Noto Sans, between two chevrons, and changes on
      the minute.
- [ ] Right side, in order: network traffic ("– b/s" twice), clipboard, updates, volume,
      network, display, the dropdown, a 1 px separator, show desktop (since Phase 11a:
      traffic, the metrics, clipboard, updates, ⋮, the separator, show desktop). All but show desktop
      are greyed out (`borderStrong`). Brightness isn't shown.
- [ ] Hovering a greyed item shows its name with "· coming soon". Clicking it does nothing.
- [ ] Show desktop minimises every window. Clicking it again brings back the same windows,
      with the previously focused one on top. Bringing up a window in between (dock,
      Alt+Tab) ends the "desktop shown" state, so the next click minimises again.
- [ ] Clicking anywhere on the bar leaves the keyboard with the focused window. Type into it
      afterwards to check.

### Dock (Phase 2)

Run `scripts/dev --outputs 2`, then check against `design/Main.dc.html`:

- [ ] Each output has a dock on the left, below the bar, 62 px wide with a 1 px border on its
      right. Maximised windows start right of it.
- [ ] The pinned apps that are installed show in the design's order, with the design's
      icons. There's no night light button (removed, 2026-12-08).
- [ ] Hovering a tile tints it within 120 ms and shows the app's name to the right after
      about 500 ms. Pressing a tile shrinks the icon slightly.
- [ ] Clicking an app that isn't running starts it. Its indicator appears: 3 px wide, 6 px
      tall, 6 px left of the tile, the same whether or not the app is focused.
- [ ] Clicking the focused app minimises it. Clicking again brings it back.
- [ ] With two windows of one app, each click brings up the next.
- [ ] An app that isn't pinned appears after the pinned ones with its own icon in Kiri's
      skin, and disappears when its last window closes. With nothing pinned (the default)
      the dock shows only running apps.
- [ ] Right-clicking an app opens its menu at the pointer: the app's own actions, then
      "Close window" (or "Close all windows"). Choosing an item works. A click outside
      closes the menu. Up/Down, Enter and Escape work in the menu, and once it closes the
      keyboard is back with the window that had it.
- [ ] Clicking a dock item leaves the keyboard with the window that had it, apart from the
      one the click brings up.
- [ ] "Pin to dock" in a running app's menu keeps it in the dock after its last window
      closes, across a shell restart; "Unpin from dock" takes it off (at once without
      windows, when they close with them). A pinned app that isn't installed is skipped
      with one warning.
- [ ] A fullscreen window covers the dock and the bar on its output only. Run
      `scripts/test-ui` for the automated version of this and of the click flow.
- [ ] Unplugging a monitor (nested: close an output, or `wlr-randr --output X --off`) removes
      its bar and dock without warnings, and they come back when it's plugged in again.

### Desktop (Phase 3)

Run `scripts/dev --outputs 2` and check against `design/Main.dc.html`:

- [ ] Each output shows the wallpaper (`#C5BEA9`) with the sun, and the big clock and date
      line above the sun's middle, under the bar and dock. Both outputs show it.
- [ ] The clock shows `HH.mm` in Montserrat ExtraBold. The date line is uppercase, in the
      system's language (English here), widely spaced, under the clock.
- [ ] At a minute change, only the digits that change roll up: the old one leaves upwards
      while the new one comes up from below, for about 400 ms. The line stays centred.
- [ ] Right-clicking the desktop opens labwc's menu (since Phase 11a, Kiri's own; see
      below). Clicking the desktop takes no focus:
      the keyboard stays with the window that had it.
- [ ] A fullscreen window covers the desktop. The clock doesn't roll under it
      (`scripts/test-ui` checks the desktop's pause and resume log lines).
- [ ] Changing `desktop.sun.color` or `desktop.sun.visible` in the config changes the sun
      without a restart.
- [ ] Without Montserrat ExtraBold or Bold (test by setting `fontDisplay` to a missing family
      in a scratch copy), the log has one `kiri.services.fonts` warning naming the
      missing faces, however many screens there are.
- [ ] Unplugging a monitor removes its desktop without warnings, and plugging it in brings
      it back. `scripts/test-ui` also checks the layout at 1920×1080, 2560×1440 and
      3840×2160 at scale 1.45.

### Popups, calendar and notifications (Phase 4a)

Run `scripts/dev --outputs 2`, open KWrite on a file, and check against
`design/Popups.dc.html` and the toast in `design/Launcher.dc.html`. Send notifications from
a terminal inside the nested session (`notify-send`, with `-A`, `-u critical`,
`-h int:value:60`).

- [ ] Clicking the bar clock opens the calendar under it: the time large, the date line in
      the system's language, the month with today in red, muted days either side.
      The chevrons and PageUp/PageDown page months.
- [ ] With notifications in the history, the column shows left of the calendar, newest app
      first, "+N more" for an app with several. With none, only the calendar shows.
- [ ] While the calendar is open, typing doesn't reach KWrite. After it closes, typing goes
      to KWrite again without clicking it.
- [ ] It closes on Escape, Super+Escape, a second click on the clock, a click anywhere
      outside it (below the bar on its own screen, and anywhere on the other screen), and
      none of those clicks reaches the window underneath.
- [ ] It drops in and fades (about 200 ms), and rises and fades out when it closes.
- [ ] A notification shows as a toast at the top right of the screen with the focused
      window, slides in from the right, and leaves after about 5 s. Resting the pointer on
      it keeps it.
- [ ] Buttons run the sender's action (`notify-send -A` prints it) and close the
      notification. A right click dismisses a card.
- [ ] A critical notification (`-u critical`) stays until dismissed.
- [ ] "Clear all" empties the history.
- [ ] A fullscreen window: no toast appears over it; the notification shows when the window
      leaves fullscreen. The calendar closes when a window goes fullscreen.
- [ ] A failed app start shows the "didn't start" toast. The dock only lists installed
      apps, so trigger it through the test hook: start the session with
      `KIRI_DEV_TEST=1 scripts/dev`, then run
      `QS_CONFIG_PATH=src qs ipc call test launch no-such-app` from the repo.
- [ ] Unplugging a monitor with the calendar open on it closes the calendar without warnings.

### Quick settings, the volume pill and the night light (Phase 4b)

Run `scripts/dev --outputs 2` and check against `design/Popups.dc.html` (quick settings) and
`design/Launcher.dc.html` (the pill). **These checks change the real machine**: volume,
Bluetooth, Wi-Fi, the power profile and monitor brightness are shared with the nested
session. Note the settings first and put them back afterwards.

- [ ] The bar shows volume, brightness, network and display between updates and the hidden
      icons arrow. Each opens quick settings under it; a second click closes it. (Since
      Phase 11a one ⋮ button does, and the wheel over it changes the volume.)
- [ ] Quick settings matches the design: four tiles, the two sliders, the power profile,
      the footer with your name. Escape and a click outside close it.
- [ ] The volume slider moves the volume (check with `wpctl get-volume @DEFAULT_AUDIO_SINK@`)
      and shows no pill while quick settings is open. Scrolling on the bar's volume icon
      changes it 5 % a notch and shows the pill.
- [ ] The volume keys change it 5 % a step, never above 100 %, and the pill shows at the
      bottom centre of the screen with the focused window, then fades. Mute shows the
      crossed speaker. (The keys reach the nested labwc only while its window has focus.)
- [ ] Dragging the brightness slider changes both monitors; the last value wins. Change
      brightness with a monitor's own buttons, reopen quick settings: the slider follows.
- [ ] The Bluetooth tile switches the adapter off and on (`bluetoothctl show`); the
      headphones reconnect afterwards.
- [ ] The power profile switch changes the profile (`powerprofilesctl get`).
- [ ] The night light tile switches it on and off. In the nested session the colour doesn't change (its
      outputs have no gamma); in the real session (after `scripts/install`) the screen
      warms from 20:00. Restart the shell: the switch is remembered.
- [ ] Do Not Disturb from its tile: a `notify-send` goes to the history without a toast.
      It's remembered across a shell restart.
- [ ] Lock and Power off are greyed in the nested session. Log out turns into "Log out?";
      waiting 3 s turns it back; a second click ends the nested session only.
- [ ] Fail soft: with Bluetooth off in rfkill (`rfkill block bluetooth`), the tile says
      "Blocked"; unblock it afterwards.

### Traffic, updates and the clipboard history (Phase 4c)

Run `scripts/dev --outputs 2`. The nested session has a clipboard of its own, so copy
inside it (KWrite, or a terminal there with `wl-copy`). Its history lives in
`.dev/cliphist.db`, away from the real one.

- [ ] Traffic shows upload on top and download below, and follows a download in Firefox
      (compare with `nload` or the system monitor). It shows dashes for a second after the
      shell starts.
- [ ] Copy three things in KWrite; Super+V lists them newest first, two lines at most each.
      Click an older one: the popup closes, and Ctrl+V in KWrite pastes it. Reopen: it's
      first now.
- [ ] Up, Down and Enter work; Delete and a right click remove an entry; "Clear all"
      empties the list; Escape and a click outside close it.
- [ ] Copy an image (Spectacle, or "Copy image" in Firefox): it shows as "Image · PNG · …",
      and picking it pastes the image.
- [ ] If you use KeePassXC: a copied password doesn't appear in the history.
- [ ] Updates (this one uses the real `checkupdates`, a minute after the nested shell
      starts): with updates pending, the bar shows the updates icon and the card appears.
      "Later" closes it; clicking the icon shows it again. "Update now" opens Ghostty with
      `arch-update`. Quit it with `n` if you don't want to update now.
- [ ] After updating (in the real session, or `arch-update` in any terminal), the icon goes
      within a minute or so.

### The system tray (Phase 4d)

Run `scripts/dev`. The nested session has its own D-Bus, so only apps started inside it
show up there: start them from a terminal in the nested session (Super+Return), for example
`steam`, `kdeconnect-indicator`, or a Discord or other Electron app.

Since Phase 11a the icons are at the top of quick settings (⋮), not under an arrow: read
"the arrow" as ⋮ and "the icons" as the grid there.

- [ ] With no tray app running, the arrow is hidden. Starting one brings the arrow; quitting
      it takes it away.
- [ ] The arrow opens the hidden icons under it. Each icon shows the app's own picture, and
      a tooltip with its name.
- [ ] A left click shows the app's window and closes the icons. Note whether the window also
      takes focus (see the plan's risk; record it in backlog B-018 if not).
- [ ] A right click opens the app's menu at the icon: entries, checkboxes and their state,
      greyed entries, submenus with "›". A submenu replaces the menu in place; "‹ Back"
      and Left return to the entry it came from. Choosing an entry does it and closes.
- [ ] Keys: arrows, Enter, Shift+F10 (or the Menu key), Escape (the menu first, then the
      icons). A click outside closes everything.
- [ ] A middle click and the wheel reach the app (for apps that use them).

### Reduced motion (Phase 4e)

In `scripts/dev`, with `{ "version": 1, "motion": { "reduced": true } }` in the dev
session's config file (the path is in the shell's first log line):

- [ ] Popups (calendar, quick settings, clipboard, the tray) fade in and out in place; they
      don't drop or rise.
- [ ] A notification fades in where it stops, without sliding from the right.
- [ ] A toggle's knob jumps to its new side; the fill still fades.
- [ ] When the minute turns, the desktop clock's changed digits cross-fade in place.
- [ ] Removing the setting brings the full motion back without a restart.

### The screen-share picker (Phase 4e)

The nested session has its own D-Bus and no portal, so in `scripts/dev` the picker is
driven by its script, from a terminal in the nested session (Super+Return), with the
labels xdg-desktop-portal-wlr 0.8.4 writes:
`printf 'Monitor: WL-1 Test\n' | ~/path/to/repo/portals/kiri-share-picker` (the output
names are in `wlr-randr`).

- [ ] A card appears centred on each screen named, with the screen's name and size.
- [ ] Enter shares (the script prints the label it was given, `Monitor: WL-1 Test`), Escape
      and Cancel decline (it prints nothing). Tab moves between the buttons, with a focus
      ring.
- [ ] Clicking Share on another screen's card shares that one (by pointer; the keyboard
      stays with the first card).
- [ ] With a fullscreen window on the focused screen, the card there takes no keyboard: keys
      still reach the window.
- [ ] Ctrl+C on the script takes the cards down.
- [ ] In the installed session: sharing a screen from Firefox (or OBS, or Discord) shows the
      cards, and the screen chosen is the one shared. Not testable nested; record the
      result the first time.

### The launcher (Phase 5)

- [ ] A Super tap opens the launcher on the screen with the focused window, 12 px from the
      dock and the bar; it scales and fades in. Compare a `grim` shot with
      `design/Launcher.dc.html`.
- [ ] Nothing typed: All is chosen, the apps are A to Z. Clicking a category filters; the
      chosen one is dark. Hovering rows and tiles shows the hover fill.
- [ ] Typing filters at once and goes back to All; the best match has the hover fill, and
      Enter starts it and closes the launcher. "kwr" puts KWrite first. A query nothing
      matches shows "No apps match “…”.".
- [ ] Down goes into the grid with a focus ring; the arrows move it; Up from the top row
      returns to the search field; typing on the grid searches. (Since Phase 11a the grid
      has the keys on open, with the first app highlighted; see below.) Tab goes through the field,
      the categories (Up and Down choose), the apps and the footer.
- [ ] An app started from the launcher comes first among equal matches next time.
- [ ] Escape, a click outside (also on another screen), a second Super tap and Super+Escape
      close it. A window going fullscreen closes it.
- [ ] Lock locks the screen (Phase 6). In the nested session Restart and Shut down are
      greyed out, with "only in the installed session".
- [ ] In the installed session: one click on Restart shows a red "Restart?", which goes back
      after 3 s or on Escape. Don't click it twice unless a restart is fine.
- [ ] Reduced motion: the launcher only fades.

### The lock screen and idle (Phase 6)

Nested session only until the owner says go (`CLAUDE.local.md`). The nested session checks
the **real** password through PAM's `login` service: three wrong tries lock the account
for 10 minutes everywhere (TTY, `sudo`), so type carefully. `recovery.md` has the way back.

- [ ] Super+L locks: the bar, dock and windows go; the sun and clock stay where they were;
      the user's name and the password row show. Compare a `grim` shot with
      `design/Lock.dc.html`.
- [ ] Typing shows dots and thickens the line; Escape empties the field. A wrong password
      says "Wrong password" under the row and stays locked; the right one unlocks, and the
      windows are back as they were.
- [ ] The Lock buttons in the launcher and quick settings lock.
- [ ] Sleep, Restart and Shut down are greyed out in the nested session. In the installed
      session (after the go): one click on Restart turns it into a red "Restart?" for 3 s;
      Sleep locks, then suspends, and waking shows the lock.
- [ ] A shell crash while locked: `scripts/test-relock` (headless) kills the shell while
      locked, checks labwc keeps every output black and locked, and that a new shell locks
      again and unlocks. In the nested session this can't be tried by hand: the dev session
      ends with its shell.
- [ ] Idle: with `"idle": { "dimAfter": 10, "lockAfter": 20 }` in the config, the screens dim
      after 10 s without input and brighten on a key; after 20 s the screen locks.
- [ ] Playing a video (MPRIS) or a fullscreen window holds idle off: nothing dims or locks
      while it plays.


### App theming (Phase 7)

`scripts/preview-themes` installs Kiri into a throwaway home under `.dev/` and opens a nested
labwc window with Dolphin, Kate and Ghostty using it, so nothing changes in the real
settings. `--screenshot DIR` takes headless screenshots instead.

- [ ] Dolphin: the sidebar in the panel colour, the content in the popup colour, the selected
      place filled ink with light text, Kiri's icons for Home, Documents, Downloads,
      Pictures and Trash. Compare with `design/Window.dc.html`; the known differences are in
      `design-notes.md`.
- [ ] Kate and System Settings: the same colours; System Settings' pages keep their own
      icons (none shows Kiri's settings ring).
- [ ] Ghostty: the background, text and 16 colours from `design/Terminal.dc.html`
      (`ls --color`, `git status`), JetBrains Mono.
- [ ] A GTK 3 app (`scripts/preview-themes gtk3-demo` or Firefox): adw-gtk3's shapes in Kiri's
      colours.
- [ ] After the install (with the owner's go): the same in the Kiri session, and in Plasma,
      Dolphin and Firefox in Kiri's colours. `scripts/uninstall` brings Breeze Dark back.

### App icons (Phase 10)

`scripts/icon-sheet` draws every installed app's icon next to Kiri's version in both themes
(`.dev/icon-sheet.png`; `--only firefox,steam --cell 128` for a closer look). In
`scripts/dev`, or the installed session after the handover:

- [ ] Dock, launcher, a notification (`notify-send -a Firefox -i firefox Hi`) and the tray
      show each app's logo as one ink shape with the logo cut out; the panel shows through
      the cut.
- [ ] Dusk (quick settings): every icon turns Dusk's light ink at once.
- [ ] An app that can't be converted (a Steam game's cover art) shows its initials, in a
      circle for games, a screen for terminals and editors, a page for documents, the tool
      shape otherwise.
- [ ] `"icons": {"apps": {"btop": "letters"}}` in the config turns btop's icon into "B"
      at once; removing it brings the logo back.
- [ ] A new app (installed while the shell runs) shows the generic app glyph for a moment,
      then its logo.
- [ ] Sharp on a scaled screen (Phase 10b): on the 4K monitor at scale 1.5, the dock's and
      launcher's logos have crisp edges, as crisp as the bar's text.
- [ ] Quick settings' "Kiri icons / App icons" switch changes every icon at once, and the
      choice is still there after a restart (`systemctl --user restart kiri-shell`).
- [ ] Fail-soft: with `KIRI_ICONS` unset (`scripts/dev` with the variable removed), the
      apps' own icons show, and the log says so once.

### The display layout (Phase 10b)

In the installed session (a nested one saves nothing):

- [ ] Arrange the screens in wdisplays, apply and close it: a "Display layout saved"
      notification shows. Opening and closing wdisplays again without a change shows
      nothing.
- [ ] Change only a refresh rate, apply, close wdisplays: it's saved.
- [ ] Log out and in: the arrangement and refresh rates are as they were.
- [ ] Unplug a screen and plug it back in: no notification, and the arrangement comes back.

### The owner's upgrades (Phase 11a)

Run `scripts/dev --outputs 2`, with a busy window (a web page, an image) behind the popups.

- [ ] Menus: right-click a dock tile, then another: the first closes and the second opens at
      its own tile. Right-click the same tile twice: it closes, then opens again, never at
      the top left. A click outside, Escape, an entry, a window going fullscreen and opening
      a bar popup each close it. Near the screen's bottom the menu opens upwards.
- [ ] Right-click the desktop: Kiri's menu at the pointer, "Open terminal" (Ghostty),
      "Arrange displays" (wdisplays) and "Show desktop" (or "Restore windows"). A left click
      on the desktop does nothing, and labwc's own menu never shows while the shell runs.
- [ ] Right-click a window's title bar: labwc's window menu, as wide and as padded as Kiri's
      menus, square corners (labwc has no setting for them).
- [ ] The bar shows CPU, RAM, GPU and Disk next to the traffic, label over value, changing
      every 2 s (Disk every minute); hovering names each in full. A game in fullscreen stops
      the sampling, and `nvidia-smi` isn't running then (`pgrep nvidia-smi`).
- [ ] `bar.metrics` in the config file (`["cpu", "disk"]`, say) shows only those, live.
- [ ] ⋮ opens quick settings with the tray icons on top. Its red dot shows with no network
      or no sound output. Its wheel changes the volume and shows the pill.
- [ ] The clipboard history and the notification history are on filled panels, readable
      over the busy window. Clipboard rows: an icon for the kind, the text, under it
      "Text", a link's host or an image's size; hovering a row shows the remove button;
      Up/Down, Enter and Delete work.
- [ ] The launcher opens with the first app highlighted: Right and Down move at once,
      typing searches (the field shows the cursor and dark border), Backspace and Ctrl+V
      and Ctrl+A work on what's typed, and Enter starts the highlighted app.
- [ ] Clicking the user's picture or name in the launcher opens Lock, Log out, Restart and
      Shut down. Log out, Restart and Shut down show their red "…?" button and need it
      clicked; in the nested session Restart and Shut down are greyed out.
- [ ] Snapping: drag a window by its title bar, then hold Ctrl: an outline shows the zone
      under the pointer, left to right: the left third, left two thirds, middle third,
      right two thirds, right third. Letting go snaps there. Without Ctrl, edges and corners
      snap to halves and quarters as before, and the outline shows sooner (200 ms).
- [ ] Super+Shift+Left and Super+Shift+Right move a window through the thirds.

### Kiri Settings (Phase 11b)

Run `scripts/dev --outputs 2`. `scripts/test-ui` covers Super+I, IPC, the desktop's menu
entry, Escape, writing, Reset and a broken file; these are the rest.

- [ ] The bar's settings button (left of ⋮) opens Kiri Settings on the page it last showed;
      the dock shows it as a running app, and Alt+Tab lists it.
- [ ] The ">" on the network, Bluetooth, Do Not Disturb and night light tiles opens
      Network, Bluetooth, Notifications and Displays, and closes quick settings.
- [ ] "Settings" in the launcher's session menu opens it and closes the launcher.
- [ ] With it open behind another window, Super+I brings it forward; `qs ipc call
      settings open sound` brings it forward on Sound.
- [ ] Every page: each control changes what it names at once (the theme, the icon style,
      the sun, reduced motion, the bar's metrics, the idle times, the night light hours),
      and `~/.config/kiri-shell/config.json` (the dev session's file) holds the change with
      everything else as it was. Reset shows only on a changed value and removes the key.
- [ ] A dropdown opens a Kiri menu under it, the chosen entry marked; Up/Down and Enter
      choose, Escape closes it.
- [ ] Break the config file (a missing brace): a change is refused, with a toast naming
      the file; the file is left as it was.
- [ ] "Open" on Network, Bluetooth and Sound starts the system tool, or is greyed out with
      a line naming one to install. Arrange starts wdisplays.
- [ ] Resize the window down to its smallest: the rows wrap, the page scrolls, nothing
      overlaps. Dusk recolours it while open.
- [ ] A game in fullscreen: nothing opens Settings by itself; Super+I opens it like any app
      the user starts, and Alt+Tab goes back to the game, still fullscreen.
