# Roadmap

Kiri is built one phase at a time. Each phase goes through the same steps:

1. Plan it.
2. Get the owner's approval.
3. Build it in small verified commits.
4. Get a fresh review.
5. Hand it over.
6. Stop.

A phase is done when every acceptance criterion holds and the handover says how each one was
checked. Checks fall into four kinds: unit tests, static checks, the smoke test, and manual
checks in the nested session.

All testing happens in a **nested** labwc session (labwc running as a window inside the
current desktop). The real session, the login screen and the KDE Plasma fallback stay
untouched. The exception is a step the owner approves for that specific conversation.

Findings from Phase 0 that shaped this roadmap are in [discovery.md](discovery.md).

---

## Phase 0: Discovery and foundation

**Goal:** prove the stack on this machine and set up a repo, dev loop and minimal shell that
everything else builds on.

**Acceptance criteria**

- The machine inventory, the stack verification (each claim with its source) and the package
  list are in `docs/discovery.md`.
- ADRs exist for the compositor, Quickshell and its version pin, session management, config
  and state locations, and the keyring.
- `scripts/dev` starts a nested labwc with the repo's config and runs the shell from the repo
  with hot reload. It leaves the host's systemd user environment and D-Bus names unchanged.
- `scripts/check` runs qmlformat, qmllint, shellcheck and the unit tests, all at zero
  warnings. A pre-commit hook runs it.
- `scripts/smoke` passes.
- The minimal shell has these pieces:
  - A tokens singleton holding the design's values.
  - `kiri.*` logging categories.
  - A config loader with defaults, validation and migration, covered by unit tests.
  - An empty top bar in the panel colour and the right height on every monitor.
- The baseline idle CPU, RSS and startup time, and how they were measured, are in
  `docs/performance.md`.

## Phase 1: Session and compositor

**Goal:** a labwc session that behaves like Windows and is safe for games, with every
supporting service started by a systemd user session.

**Acceptance criteria**

- `labwc/rc.xml` has the Windows-like keys and behaviour:
  - Super on release opens the launcher. Until Phase 5 it's bound to a placeholder that
    logs.
  - Alt+Tab switches windows.
  - Windows snap to edges and corners.
  - `ToggleShowDesktop` (Super+D).
  - Sensible window rules.
- A labwc theme built from `design/Window.dc.html`:
  - Title bar 38 px, in the panel colour, with a centred title and the app icon on the left.
  - Three circular dark buttons, 20 px, with the close button hovering red (`#C23A30`).
  - 1 px border in `#8E8873`.
  - Window corner radius: whatever labwc can do, with the gaps written down.
- Game settings:
  - `<allowTearing>` and `<adaptiveSync>` set for fullscreen games.
  - `<hdr>` left **off** until it has been tested on NVIDIA (labwc's HDR needs the Vulkan
    renderer).
- Portals:
  - `wlr` handles screencast and screenshot, `gtk` handles file pickers.
  - Secret goes to `kwallet` (see ADR 0005).
  - Notifications are handled by the Kiri notification server.
  - Plasma's D-Bus-activatable notification service can't start in this session.
- A polkit agent, the KWallet secret service and the uwsm environment are all in place.
- A systemd user unit for the shell with restart-on-failure, logging to the journal.
- The labwc protocol filter (`allowed_interfaces`) lets the shell use every privileged
  protocol it needs.
- Install and uninstall scripts write only to `~/.config` and user units, and only when the
  owner asks for an install.
- Tested nested only.
- Separately, and only with the owner's go: one real-session test on NVIDIA. It checks
  tearing, VRR and direct scanout, and comes with documented TTY recovery steps first.

## Phase 2: Shell core

**Goal:** the shared building blocks, plus the top bar and dock as drawn, on every monitor.

**Acceptance criteria**

- Tokens are complete for Tokens, Motion, Controls and Icons.
- Shared components come from `Controls.dc.html`: buttons, segmented control, toggle, slider,
  tooltip and menu. The tray icon set comes from `Icons.dc.html`.
- The top bar matches the design:
  - Height 26 with a 1 px border.
  - Clock in the middle, ticking on the minute.
  - The status area is built, with each widget greyed out or hidden until its Phase 4
    service exists.
- The dock matches the design:
  - Width 62.
  - 48 px buttons with 40 px icons.
  - Pinned apps and running apps (foreign-toplevel).
  - The active indicator is 3×20 and the running indicator is 3×6.
  - Hover and press motion as drawn.
- The bar and dock never take keyboard focus.
- They stay below fullscreen windows, and that is checked nested.
- Monitors that are hot-plugged are handled, tested with two nested outputs.

## Phase 3: Desktop

**Goal:** the wallpaper and the large clock, drawn by the shell on the background layer.

**Acceptance criteria**

- A flat wallpaper colour with the sun:
  - The sun's colour and visibility come from config (`desktop.sun.*`).
  - The colour options come from the design.
- The big clock (Montserrat ExtraBold 224) and the date line (18, letter-spacing 0.42em,
  uppercase). The clock ticks on the minute and the digits roll for 400 ms.
- A rule for placing the sun and clock on screens other than 1920×1080: the owner's screens
  are about 2649×1490 and 2560×1440 logical. The owner approves the rule.
- No timers apart from the minute tick, and nothing is animated while idle.

## Phase 4: Popups and notifications

**Goal:** every popup, the notification system and the status widgets.

**Acceptance criteria**

- A notification server (the only one running), with popups and history. Grouping and
  formatting logic is unit tested.
- Automatic Do Not Disturb while a window is fullscreen. Held notifications are shown
  afterwards.
- The calendar popup, with today in `#C23A30`.
- Quick settings:
  - Volume (PipeWire).
  - Brightness: hidden unless a backend exists. DDC/CI through `ddcutil` is optional and
    decided in this phase.
  - Network (NetworkManager). This machine is Ethernet-only, so the tile shows the active
    connection type.
  - Bluetooth.
  - Power profile.
  - Do Not Disturb.
  - Night light, if the owner approves a gamma tool.
- Clipboard history through `wl-clipboard` and `cliphist`, since Quickshell has no
  data-control. Clipboard contents are never logged.
- Network traffic from `/proc/net/dev`, on a timer that stops while hidden.
- The updates indicator uses `checkupdates`, which never needs root. "Update now" opens a
  terminal and never runs `sudo` from the shell.
- A system tray with a hidden-icons overflow.
- OSD and toast as drawn.
- Popups grab the keyboard only while open, and let go on Escape, a click outside or focus
  loss.
- Each failure is soft: no Bluetooth adapter, no battery, PipeWire restarting.

## Phase 5: Launcher

**Goal:** the launcher from `design/Launcher.dc.html`.

**Acceptance criteria**

- App search over desktop entries. Ranking is unit tested and covers exact, prefix,
  word-start and fuzzy matches, plus recently used apps.
- Categories as drawn.
- The power actions (lock, restart, shut down) go through logind.
- Super opens it and Escape, a click outside or focus loss closes it.
- It's created lazily and unloaded after being closed for a while, if that measurably saves
  memory.

## Phase 6: Lock and idle

**Goal:** a safe lock screen, idle dimming, and idle rules that respect games and media.

**Acceptance criteria**

- `docs/recovery.md` has TTY recovery steps, **tested** before anything else in this phase
  ships.
- A lock screen through ext-session-lock and PAM, matching `design/Lock.dc.html`.
  - Known gaps: "Switch user" needs display-manager support, and the keyboard-layout chip
    has no confirmed data source. Both are decided with the owner.
- Idle dimming, then lock, then suspend, with configurable timeouts.
- Idle is inhibited while media plays (MPRIS) or a fullscreen game runs.
- Tested nested only. A real-session lock test happens only after recovery has been tested
  and the owner says go.

## Phase 7: App theming

**Goal:** apps that match the shell, all generated from the tokens.

**Acceptance criteria**

- GTK 3 and 4, and Qt 5 and 6, themes generated from the tokens. The Files window design can
  only be approximated, and the differences are written down.
- A cursor theme and fonts: Noto Sans for the UI, Montserrat for big moments, JetBrains Mono
  for the terminal.
- An icon theme, chosen with the owner.
- The terminal colour scheme from `design/Terminal.dc.html`, with the terminal chosen with
  the owner. Alacritty is already installed.

## Phase 8: Hardening and distribution

**Goal:** fast, robust and packageable.

**Acceptance criteria**

- A performance pass against the Phase 0 baseline, with any regression explained or fixed.
- A failure-mode pass:
  - PipeWire killed.
  - A monitor unplugged (nested output removed).
  - No battery and no Bluetooth.
  - A corrupt config.
- A PKGBUILD, install and uninstall scripts, README, CHANGELOG, a licence (the owner
  chooses), and semantic versioning.

## Phase 9: The owner's requests after the first release

**Goal:** the dock, icons, colours and monitors the way the owner uses them daily.

**Acceptance criteria**

- The dock has no built-in pinned apps. It shows running apps, and a right click pins or
  unpins one.
- Every app icon the shell draws gets Kiri's duotone skin live, without generated icon files
  (ADR 0009).
- Dark mode: the design's Dusk theme, switched in quick settings, for the shell and the apps
  Phase 7 themes.
- Only the main monitor shows the bar, dock, clock, sun, popups and the lock screen's form;
  every other monitor shows only the wallpaper.
- The monitors can be arranged under labwc, and the layout persists across logins.

## Phase 10: App logos in Kiri's style

**Goal:** every app the shell shows keeps its own logo, drawn the way the design draws
icons: one ink shape with the logo cut out (ADR 0010).

**Acceptance criteria**

- Dock, launcher, notifications and tray show each app's logo converted to Kiri's style, in
  Kiri and in Dusk, with no shader (the duotone skin of ADR 0009 is gone).
- An icon that can't be converted (cover art, an unreadable file) shows the app's initials
  cut out of the design's container for its category.
- A config setting picks another source for an app's icon, or the initials.
- Conversion happens once per icon and is cached; nothing runs while idle.
- The owner has seen every installed app's result before the defaults are settled.

## Phase 10b: The owner's follow-ups to Phase 10

**Goal:** what the owner found in the installed Phase 10 (2026-12-08).

**Acceptance criteria**

- App icons are sharp on a scaled screen (the owner's 4K monitor at scale 1.5).
- A switch in quick settings, and config `icons.style`, choose between logos in Kiri's style
  and the apps' own icons; the choice is kept across restarts.
- The screen arrangement is kept across logins without a separate save step: the shell
  saves it after the user changes it, never the arrangement kanshi or labwc makes at login
  or when a screen is plugged in.

## Phase 11a: The owner's upgrades

**Goal:** the owner's upgrade list of 2026-12-08, apart from what needs the Settings window
(Phase 11b). The choices are in `design-notes.md`.

**Acceptance criteria**

- The dock shows no indicator for the focused app; open apps keep the running bar.
- Menus behave: one is open at a time, a click outside or on another tile closes it, the
  same tile toggles it, and it opens at its own tile, never the top left.
- The desktop's right-click menu is Kiri's, drawn like the dock's; a left click opens
  nothing. labwc's window menu takes Kiri's colours and sizes as far as labwc allows.
- The bar shows CPU, RAM, GPU and storage use next to the traffic, chosen with
  `bar.metrics`, sampled only while visible, and hidden when a source is missing.
- One ⋮ button opens quick settings in place of the volume, brightness, network, display
  and hidden-icons buttons; the tray icons are in quick settings.
- The clipboard and notification histories sit on filled panels; clipboard entries are
  rows that say what they are.
- Day and month names follow the system language (English, US), with the 24-hour clock
  and weeks from Monday.
- Windows snap to edges, corners and zones (thirds and two thirds), by drag and by keys.
- The launcher opens with the keys on the apps, typing still searches, and the user's name
  opens a session menu (Lock, Log out, Restart, Shut down).

## Phase 11b: Kiri Settings

**Goal:** a Settings window for what `config.json` and the quick settings hold, chosen by
the owner on 2026-12-08. **Status:** built on 2026-12-09. Planned and built on 2026-12-09 while the owner was away, at their
request ("full auto mode", no approvals in between); the choices are in `design-notes.md`
and ADR 0011.

**Scope**

- **The window:** an ordinary window (a Quickshell `FloatingWindow`, so it shows in the dock
  and Alt+Tab, moves and resizes), titled "Kiri Settings", one at a time. A page list on
  the left, the page on the right, in Kiri's tokens and controls (no new design).
- **Pages:** Network, Bluetooth, Sound, Displays (brightness, arranging, the main screen,
  the night light), Appearance (theme, icon style, the sun, reduced motion), Bar (the
  metrics), Notifications, Idle and lock, Clipboard, Updates, About. Each shows what Kiri's
  services know and change; for what Kiri doesn't do itself (Wi-Fi networks, pairing,
  sound devices), a button opens the installed system tool.
- **Writing the config:** one key per change, keeping everything else (ADR 0011);
  "Reset" removes the key. A file with an error is never written over: a toast says so.
- **Ways in:** a settings button left of ⋮ in the bar; a ">" on each quick settings tile
  opening its page; "Settings" in the desktop's menu and the launcher's session menu;
  Super+I; "Kiri Settings" in the launcher (a desktop entry the install adds); and
  `qs ipc call settings open [page]`.

**Acceptance criteria**

- Every way in opens the window at the right page; a second open brings the same window
  forward, on the page asked for.
- Each control changes what it names, live, and the config file holds the change, with the
  user's other keys untouched; "Reset" puts the default back by removing the key.
- A config file with an error isn't written over, and the user is told.
- The window takes the keyboard only while focused, like any app, and never covers a
  fullscreen game (it's an ordinary window).
- `scripts/test-ui` covers the window, its ways in and a written setting applied live;
  `ConfigEdit.js` has unit tests; the log stays free of warnings.

## Later, optional

- A greetd greeter as the login screen. The owner decides whether to do it.
- The design's Auto theme (Dusk arrives in Phase 9).
