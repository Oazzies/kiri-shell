# Design notes

The design files in `design/` are the source of truth for visual values. This file records
where they conflict with each other, or leave something open, and what was decided. Every
entry gives the date and who decided.

> The design files call the product "Greige" (its working name). The product is Kiri
> (ADR 0007); where the design says "Greige", read Kiri.

## Motion durations: the examples win (2026-12-06, owner delegated the choice)

The two parts of `Motion.dc.html` give different durations for three components:

| Component | Durations panel | Animated example | Token |
|---|---|---|---|
| Toggle knob | Instant, 120 ms | 160 ms enter | `durationToggle` 160 |
| Notification | Quick, 200 ms | 240 ms enter, slides 24 px | `durationNotification` 240 |
| Minimise | Base, 280 ms | 320 ms exit, into its icon | `durationMinimise` 320 |

**Decision:** the component examples win.

- Each example is drawn for one component, with keyframes, so it's the more deliberate value.
  The Durations panel reads as a summary of the scale.
- The notification slide travels 24 px, the longest movement in the design. 240 ms keeps its
  speed close to the 8 px popup drop at 200 ms.
- The four-step scale (120, 200, 280, 400) still applies to everything else.

Minimise can't be built on labwc either way (see `discovery.md`). Its token is kept for
reference only.

## Window frame details the design doesn't cover (2026-12-06, chosen in Phase 1)

`Window.dc.html` draws one active window. labwc also needs values for other states and for
its own surfaces. These were picked from the same palette:

| What | Choice | Why |
|---|---|---|
| Inactive window | Same title bar fill. Title text `inkSoft`, buttons `borderStrong` | Unfocused windows read as muted without changing the frame's shape |
| Minimise and maximise hover | Button fill `inkSoft` | The design gives only the close button a hover colour, but every button needs some feedback. Close keeps its `dangerFill` hover. |
| Restore button (maximised window) | The maximise chevron turned down | The design only draws maximise |
| Window menu, desktop menu | `popup` fill, `borderStrong` outline, `hoverOnPopup` highlight | Same as Kiri's own popup menus |
| Alt+Tab switcher | `popup` fill, `border` outline; the selected row is `hoverOnPopup` with a `borderStrong` outline; the previewed window gets a 2 px `ink` outline | Popup look. labwc's switcher can't round its corners. |
| Snap preview | 2 px `ink` outline, no fill | A filled overlay would need a translucent colour, and the design uses flat opaque fills |
| Toggled-keybind indicator | `borderStrong` instead of labwc's red | Red is reserved for the sun, today and warnings |

Measured in a headless screenshot (kwrite, server-side decorations):

- title bar 38 px;
- 20 px buttons, 8 px apart, 12 px from the right edge, vertically centred;
- title text 10 pt Noto Sans semibold (13.3 px), centred. The design's 13 px is 9.75 pt, and labwc
  only takes whole points, so it rounds to the nearest (`discovery.md` §7);
- `#DCD6C4` fill and `#8E8873` border, exact.

The design's 1 px line under the title bar isn't drawn, because labwc has no theme key for
it. Bottom corners are square. Both are listed in `discovery.md`.

## Bar, dock and controls details the design doesn't cover (2026-12-06, chosen in Phase 2)

The owner decided how the dock behaves. The rest are defaults picked in Phase 2 and shown
in the Phase 2 plan.

**Decided by the owner:**

- **The dock is an app bar in one list.** Pinned apps come first, in the design's order,
  then running apps that aren't pinned, in the order they opened. There's no divider.
- **The pinned apps** mapped the design's slots to the owner's apps until Phase 9. Since
  then nothing is pinned to begin with, and the owner pins apps from the dock's menu (see
  "Phase 9" below).
- **Clicks work like Windows:**
  - an app that isn't running starts;
  - an unfocused window comes to the front;
  - the focused window minimises;
  - with several windows, each click brings up the next one;
  - right-click opens a menu with the app's own actions, then "Close window" or "Close all
    windows".

**Defaults picked in Phase 2:**

| What | Choice | Why |
|---|---|---|
| Tooltip gap | 6 px from the item (`tooltipOffset`) | The design draws tooltips without their anchor |
| Disabled controls | 50 % opacity (`disabledOpacity`) on toggles and sliders; disabled buttons use the outlined look with `borderStrong` text | Only the disabled button is drawn |
| Greyed-out bar and dock items | `borderStrong` (`controlDisabledText`) ink, no reaction to clicks, tooltip "· coming soon" | Features arriving in Phase 4 stay where the design puts them |
| Night mode | Last in the dock, after the app list, greyed out | It's a toggle, not an app. Night light arrives in Phase 4. |
| Network traffic | "– b/s" up and down | No data source until Phase 4 |
| Brightness | Hidden | There's no backend for external monitors (Phase 0) |
| Clock | `HH:mm`, doesn't react to clicks | The calendar arrives in Phase 4 |
| Apps that aren't pinned | Their own theme icon, in the maker's colours | Recolouring would need a shader, which the rules forbid |
| A pinned app that isn't installed | Hidden, with one warning in the log | Fail soft |

The icons are drawn with Qt Quick Shapes from the design's SVG markup (`theme/IconData.js`)
rather than as SVG images, to save memory (`performance.md`, Phase 2). The shapes match the
SVG rendering within antialiasing.

## Desktop details (2026-12-06, chosen in Phase 3)

**Decided by the owner:**

- **Placement scales with the screen.** The design's 1920×1080 frame is scaled to fit each
  screen, keeping its proportions, and centred (`desktop/DesktopLayout.js`). On a 16:9
  screen that's the design exactly, enlarged: at 2560×1440 the sun is 947 px and the clock
  299 px. A screen of another shape gets the same composition at the largest size that fits,
  with wallpaper around it.
- **Every monitor** shows its own sun, clock and date.
- **The date line follows the system's language** ("SUNDAY · 06 DECEMBER"). Until Phase 11a
  it followed `LC_TIME`, which is Dutch on the owner's machine; the owner asked for their
  system language, English (US), keeping the 24-hour clock and weeks from Monday.
  `services/Time.qml` picks the locale name in the order `LC_ALL`, `LC_MESSAGES`, `LANG`.

**Defaults picked in Phase 3:**

| What | Choice | Why |
|---|---|---|
| Clock format | `HH.mm`, with a dot | As the design draws it ("15.12"). The bar's clock keeps `HH:mm`. |
| Centre line | 5 px right of the frame's middle, for both the sun and the clock | The design's `padding-left: 10px` on the clock row |
| Clicks on the desktop | Pass through to labwc (until Phase 11a: the desktop now opens Kiri's own menu) | labwc opens its root menu on a desktop click. A desktop that took clicks would hide it. |
| The roll | Only the characters that change roll; the line slides to its new width at the same time | Montserrat's digits differ in width |
| Roll under fullscreen | Skipped: the characters change at once | Nobody sees it, and a game shouldn't share the GPU with it |
| A missing display font | Qt draws the nearest font; the log gets one warning per session naming the missing faces (`services/Fonts.qml`) | Fail soft |
| Kerning | Each character sits where it would in the whole kerned string | Montserrat kerns pairs such as "7." by up to 15 px. Placing characters by their own widths moved the line visibly. |

The clock matches the design within antialiasing: compared with Firefox's rendering of
`design/Main.dc.html` at 1920×1080, the ink boxes of the clock, date and sun are within
1 px, and about 1 % of the clock's pixels differ (glyph edges).

## Popups and notifications (2026-12-06, chosen in Phase 4a)

**Decided by the owner:**

- **The clock opens the calendar with the notification history beside it**, as
  `design/Popups.dc.html` lays out the two sections. The status icons will open quick
  settings (Phase 4b).

**How popups work** (`services/Popups.qml`, `components/PopupSurface.qml`):

- A popup is its own layer-shell window (a surface the compositor stacks above normal
  windows, on its "Top" layer), covering its screen below the bar. Its content hangs 14 px
  under the bar (the popups file's spacing; toasts keep the 12 px of `Launcher.dc.html`), centred on the button that opened it and kept 16 px from the screen's
  edges. One popup is open at a time.
- While open it holds the keyboard (layer-shell "exclusive" focus), so Escape works whatever
  had focus. It lets go as soon as it starts closing, and the keyboard goes back to the
  window that had it.
- It closes on Escape, a click outside it (on any screen; the click doesn't reach the window
  underneath), a second click on its button, another popup opening, any window going
  fullscreen on any screen (a game there needs the keyboard the popup holds), or its
  monitor being unplugged. It doesn't open on a screen with a fullscreen window.
- **Super+Escape** is a labwc keybind that closes any popup through `qs ipc`. labwc handles
  its own keybinds before a surface holding the keyboard sees them, so it's the way out if a
  bug ever left a popup holding the keyboard.

**Defaults picked in Phase 4a:**

| What | Choice | Why |
|---|---|---|
| Calendar placement | The calendar card stays centred under the clock; the history column grows to its left | The design puts the history left of the calendar. The calendar doesn't jump when the first notification arrives. |
| Gap between history and calendar | 48 px | The gap between the sections in the design's frame |
| History while empty | Hidden; only the calendar shows | The design draws no empty state |
| The "Notifications" heading | On the popup's transparent background, as drawn | **Open question:** over a dark window the heading and "Clear all" are hard to read. A popup-coloured strip behind them would fix it, but changes the look. |
| Several notifications from one app | The newest card, then a "+N more" button that opens the rest ("Show less" closes them) | The plan's grouping; the design doesn't draw it |
| Clicks on a card | Left: the notification's default action, if it has one. Right or middle: dismiss. | The design has no close button on cards |
| Toasts | At most 3 at once, top right of the main screen (until Phase 9, the screen with the focused window). 5 s unless the sender asks otherwise; the pointer resting on a toast restarts its time. | The design draws one toast; the rest is the notification spec's usual behaviour |
| Critical notifications | Stay until dismissed | Notification spec |
| Do Not Disturb (manual) | Only critical notifications show; the rest go straight to the history. Switched from quick settings (Phase 4b). | Plan |
| A fullscreen window | Every new notification is held, critical ones too. When it ends, the newest 3 of those Do Not Disturb would show appear; the rest are in the history | Nothing may cover a game |
| A sender replacing its notification | It moves to the top of the history and toasts again | A media player's "Now playing" updates, as in the design's toast |
| Transient notifications | Leave no history entry: they expire when their toast ends, or at once if they don't toast | Notification spec |
| The shell's own messages (a failed app start) | Show through Do Not Disturb, like critical ones, but are held under fullscreen | They answer something the user just did |
| Shell reload (development) | The history comes back without toasts | Quickshell announces kept notifications again after a reload |
| History size | 50; older ones expire | Plan |
| Notification text | Plain text only, never markup or links. A card shows 4 lines of body, a toast 1 | Safer, and the cards stay compact |
| A notification's icon | Its own picture as it is, else its app's icon in Kiri's skin (Phase 9, ADR 0009), else the generic app icon | Kiri's colours on every app icon |
| Today in the calendar | `#C23A30` (`dangerFill`), as the popups file draws it | The roadmap mentions the sun's red; the design file wins |
| Paging months | The two chevron buttons, or PageUp/PageDown | Keyboard users get it for free |
| App launch failure (B-016) | A toast from "Kiri": "*App* didn't start", with the reason | The design's toast |

What can't be built as drawn: nothing in 4a. The design's toast has a media button
("Pause"); notifications with actions show buttons as on the history cards instead.

## Quick settings, the volume pill and the night light (2026-12-07, chosen in Phase 4b)

**Decided by the owner:**

- **Volume, brightness, network and display open one quick settings panel**, as
  `design/Popups.dc.html` draws it. Brightness, hidden since Phase 2, is back in the bar
  between volume and network whenever a monitor answers DDC/CI. This replaces the Phase 2
  rows for brightness and the night mode button above.
- **One brightness level for every monitor**, set over DDC/CI (the monitor's own control
  channel on the video cable) with `ddcutil`. The slider shows the first monitor's level.
- **The night light is a schedule** run by `wlsunset`: warm (4000 K) from 20:00 to 07:00,
  easing in and out. The times and warmth are in `config.json` (`docs/config.md`).
- **Do Not Disturb and the night light switch are remembered** in the shell's state file,
  `~/.local/state/kiri-shell/state.json` (ADR 0004's state folder). The shell writes it
  atomically. It never writes `config.json`.
- **The volume keys are labwc keybinds running `wpctl`**, so they work even with the shell
  down. The pill shows whenever the output's volume or mute changes, from anywhere, except
  while quick settings is open.
- **Session buttons:**
  - Lock is greyed until the lock screen (Phase 6).
  - Log out and Power off ask once: the button turns into "Log out?" / "Power off?", and a
    second click within 3 s does it.
  - In a development session, Power off is greyed, and Log out quits the shell and ends only
    that session's labwc.

**Defaults picked in Phase 4b:**

| What | Choice | Why |
|---|---|---|
| Muted volume | The speaker with a cross where its waves are (`volumeMuted`), on the bar and the pill. The pill's bar and value, and the slider's label ("Muted") and value, turn soft ink. | The design draws no muted state |
| How long the pill stays | 1.5 s after the last change, then fades like a popup (200 ms in, 140 ms out) | Not in the design. Motion.dc.html has no pill motion. |
| Where the pill shows | The main screen (until Phase 9, the screen with the focused window). Never on a screen with a fullscreen window. Clicks pass through it. | Like the toasts |
| Scroll on the volume icon | 5 % a notch, the same step as the volume keys (`Tokens.volumeStep`). It shows the pill. | Common, and harmless |
| The volume keys' limit | `wpctl -l 1`: never above 100 %. They replace labwc's default keybinds, which used `pactl` with no limit. | Hearing safety |
| Microphone mute key | Toggles the default input's mute, without a pill | The design has no input pill |
| Moving a muted volume up | Unmutes | It's meant to be heard |
| The network tile | Shows the connected device, Wi-Fi before wired. "Wi-Fi" with the network's name, or "Ethernet" / "Connected". "Sign-in needed" or "No internet" when NetworkManager's check says so. Wi-Fi switches on and off from the tile; Ethernet only shows its state. | A wired connection has nothing to switch here. NetworkManager names a wired network after its interface, so no name is shown. |
| The Bluetooth tile | Switches the adapter; "N connected", "On", "Off" or "Blocked" (rfkill). Hidden without an adapter. | Pairing belongs to the system settings |
| The night light tile | "From 20:00" when off or by day, "Until 07:00" while on at night. After wlsunset fails it shows off with "Unavailable" and the log says why. A click then switches it off for good; the next click switches it on and tries again. | The design's off tile says "From 20:00" |
| The night light on the dock | Removed (2026-12-08); the quick settings tile stays | The owner asked for it gone from the dock |
| The power profile | "Power saver", "Balanced" and, where the machine has it, "Performance". Hidden without power-profiles-daemon. | Quickshell can't tell the daemon is missing, so the shell asks the system bus once at start |
| Segmented control height | 36 px in quick settings, as the popups file draws it; 32 px elsewhere (`Controls.dc.html`) | The two design files differ |
| The footer's name | The account's full name, else the login name. The battery shows only on a machine with one. | The design has "[user] · battery 87%" |
| Brightness writes | At most one write per monitor at a time; during a drag only the latest value waits. Read again each time quick settings opens. | DDC takes about 0.3 s a command |

**What's checked automatically, and what isn't:** PipeWire, NetworkManager, BlueZ,
power-profiles-daemon and the monitors are the real machine's, even from a nested session.
So `scripts/test-ui` only reads them, apart from a 1 % volume nudge and one volume-down
step, each put back at once. Switching Bluetooth, Wi-Fi, the profile and brightness are
manual checks (`docs/testing.md`). The night light's colour can only be seen in the real
session: in the test and nested sessions wlsunset runs on their own outputs.

## Traffic, updates and the clipboard history (2026-12-07, chosen in Phase 4c)

**Decided by the owner:**

- **Updates:** Kiri checks for updates itself and posts the card `design/Popups.dc.html`
  draws: "14 updates available", the notable packages, "Restart needed after." when it
  applies, and "Update now" / "Later". CachyOS's own updater (cachy-update) also sends a
  daily "updates available" notification. In the Kiri session that one goes to the history
  without a toast, so there's never a second card. Its other notices toast as usual, and
  Plasma is untouched.
- **The clipboard popup**, which the design doesn't draw, is built like the notification
  column: a "Clipboard" heading with "Clear all", then one card of entries, newest first.
  Super+V opens it.
- **The history keeps the newest 100 entries** across logins (`clipboard.maxItems`).

**Defaults picked in Phase 4c:**

| What | Choice | Why |
|---|---|---|
| Traffic units | Bits per second, decimal prefixes: "0.0 b/s", "12.3 kb/s", "4.5 Mb/s". One decimal under 100, whole numbers from 100. | The design writes "b/s" |
| Traffic lines | Upload on top, download below; the tooltip says "Network traffic: 4.5 Mb/s down, 120 kb/s up" | The icon's arrows point up on top, down below |
| Traffic source | The device the network tile shows, read once a second while any bar shows; paused while every screen has a fullscreen window | The kernel has no event for traffic; the rules allow this one timer |
| Traffic width | As wide as "888 Mb/s", so the icons to its right never shift | Steady bar |
| The updates icon | Shown only while updates are pending; the tooltip has the count; a click shows the card again, even in Do Not Disturb | The design labels it "Updates available" |
| When the card comes | When the count goes up. "Later" closes it until then. A card still in the history follows the count without a toast; after a partial update, the next rise is announced again. | Not nagging |
| Update checks | A minute after start, every 2 hours (`updates.interval`), and half a minute after pacman writes its log, so the icon clears soon after updating. Held while a window is fullscreen. | checkupdates downloads the package lists, so not more often |
| Notable packages | Kernels, mesa, NVIDIA, systemd, glibc, in that order; otherwise the first two alphabetically | The design's example names the kernel and mesa |
| "Restart needed after." | When a kernel, NVIDIA, systemd or glibc is updated | They only take effect after a restart |
| "Update now" | Ghostty running `arch-update` (`updates.command`), started like an app | The password prompt and every choice stay in the terminal; the shell never runs sudo |
| Clipboard rows | Up to two lines of text, cut short with "…"; images as "Image · PNG · 12 KiB" in soft ink | Thumbnails would cost a process per row |
| Clipboard clicks | Left click or Enter puts it back and closes; right click or Delete removes it; Up and Down move | Like the notification cards' right click |
| Empty clipboard | "Nothing copied yet"; "Clipboard history unavailable" when wl-paste or cliphist is missing | |
| Passwords | Not stored when the password manager marks them sensitive (KeePassXC and others using KDE's hint) | cliphist skips them |

The Phase 2 row for network traffic above ("– b/s") is replaced by this.

## The system tray (2026-12-07, chosen in Phase 4d)

**Decided by the owner:**

- **Every app tray icon sits behind the "Show hidden icons" arrow**, as the design shows the
  bar: no app icons beside it, so the bar never grows. The arrow shows only while some app
  has a tray icon.
- **The hidden icons are a small grid**, up to five a row, in a popup card under the arrow.
  The design doesn't draw it.
- **A submenu replaces the menu's entries in place**, with a "‹ Back" entry first, rather
  than opening beside it.

**Defaults picked in Phase 4d:**

| What | Choice | Why |
|---|---|---|
| Left click | Asks the app to show itself, and closes the hidden icons; an app with only a menu opens it | What other trays do |
| Right click | The app's menu, in the design's menu style (`Controls.dc.html`), at the icon | |
| Middle click, wheel | Passed to the app | Some apps use them (volume, play/pause) |
| Keys | Arrows move, Enter activates, the Menu key or Shift+F10 opens the menu, Escape closes the menu, then the icons | Like the clipboard history |
| In menus | The design's checkbox and radio button (Controls "Selection", 20 px) in a mark column; disabled entries in the disabled colour, skipped by the keys; a submenu has the calendar's chevron. Right opens it, Left or Backspace goes back, to the entry it came from | The design's menu has none of these; its own controls are reused |
| App menu icons | Not drawn | The design's menu has none |
| Icons | As the app supplies them, 16 px, never recoloured; the generic app icon when the theme lacks one | Recolouring other apps' icons breaks many |
| Order, status | The order apps registered; idle ("Passive") items shown too; no mark for "needs attention" | Everything is hidden behind the arrow anyway; red is kept for the sun, today and warnings |
| Cells | 28 px squares with the bar's hover tint and radius, 4 px apart, 6 px padding | Matches the bar's buttons |

The menu reopens its window when a submenu needs a different height, because a shown menu
that resizes stops being drawn (backlog B-022). It shows as the menu's drop-in again.

## Reduced motion (2026-12-07, Phase 4e)

The design's Motion page says: "Reduced-motion setting: fades only, at 120 ms." The setting
is `motion.reduced` in the config file ([config.md](config.md)); there's no tile for it,
since quick settings in the design has none. With it on:

| What | Full motion | Reduced |
|---|---|---|
| Popups, menus, tooltips, the volume pill | Drop 8 px and fade in (200 ms); rise 4 px and fade out (140 ms) | Fade in and out in place, 120 ms each way |
| Notification toasts | Slide 24 px from the right (240 ms) | Fade in place, 120 ms |
| Dock button press | Scales to 0.92 | No scale |
| Toggle knob | Slides (160 ms) | Jumps; the fill still fades (120 ms) |
| Desktop clock digits | Roll up (400 ms), the slot slides | Cross-fade in place (120 ms), the slot jumps |
| Hover and focus tints | 120 ms fade | Unchanged: already a 120 ms fade |

Exits normally run at 0.7 of the entry time; reduced-motion fades take the same 120 ms both
ways. The design's own numbers stay in `Tokens.qml` as the `…Full` tokens.

## The screen-share picker (2026-12-07, Phase 4e)

**Decided by the owner:** when an app asks to share a screen, a card appears on **each**
screen that can be shared, and the user picks by answering on the screen they mean. The
design doesn't draw it; it's built from the popup card and the design's buttons.

| What | Choice | Why |
|---|---|---|
| Card | 300 px wide, centred on its screen, popup colour, 1 px border, 10 px radius, 18 px padding | The quick-settings card's padding; a centred card because nothing on the bar opened it |
| Text | "Share this screen?" (14 px, semibold), then the screen's name and size in device pixels, such as "DP-3 · 2560 × 1440", in soft ink | The name is what the app will show; the size tells two similar monitors apart |
| Buttons | Cancel (secondary), Share (primary), right-aligned | The design's button pair |
| Keyboard | The card on the focused window's screen takes the keyboard, like a dialog, until the request ends: Enter shares, Escape cancels, Tab moves between the buttons. The other cards answer to clicks only (labwc keeps the keyboard with the card that holds it). Under a fullscreen window no card takes the keyboard | One keyboard target; the others still work by pointer; a game keeps its keys |
| Layer | Top, card-sized: the rest of the screen stays visible, and a fullscreen window stays above it | Never cover fullscreen |
| Motion | Fades and grows in from 0.94 (200 ms), fades out (140 ms) | Popup timing |
| Answering | Cancel or Escape on any card declines; a new request declines the one still open; an unplugged screen's card goes; no answer within five minutes declines; a shell that restarts declines what the old one was asking | Nothing is ever shared without a click or key |

Sharing single windows isn't offered (backlog B-024).

## The launcher (2026-12-07, Phase 5)

**Decided by the owner:** Restart and Shut down take a second click; Lock is greyed out
until the lock screen (Phase 6); with nothing typed the apps are listed A to Z.

| What | Choice | Why |
|---|---|---|
| Screen | The main screen (until Phase 9, the one with the focused window). A Super tap while it's open closes it | Where the user is working |
| Place and size | 780 × 660, 12 px from the dock and from the bar, as drawn. On a smaller screen it shrinks to fit | The design's numbers |
| Motion | Scales from 0.94 and fades in over the base duration (280 ms); the exit takes 0.7 of that | `Motion.dc.html`'s launcher |
| Apps listed | Every desktop entry not marked `NoDisplay` | Quickshell 0.3.2 exposes no `OnlyShowIn`, so a few apps meant only for KDE may show |
| Categories | Development ← Development; Games ← Game; Internet ← Network; Multimedia ← AudioVideo, Audio, Video, Graphics; System ← System, Settings; Utilities ← Utility, Office, Education, Science. An app with none of these shows under All only | The freedesktop main categories closest to the design's names |
| Search | Name, generic name and keywords, case and accents ignored. Best first: exact, prefix, word start, substring, then the name's letters in order (two letters or more). The name counts more than the generic name, which counts more than a keyword. Recently used apps (the last 20, in the state file) go first within the same kind of match. Ties A to Z | Predictable: a closer match always wins, recency only breaks ties |
| Typing | Goes back to All, as the design's script does, and highlights the best match (the hover fill); Enter starts it | One key to launch |
| Keys | The search field has the keyboard on open. Down goes into the grid; arrows move there; Up from the top row goes back; typing a letter on the grid searches. Tab: search, categories (Up and Down choose), apps, footer buttons. Escape lets go of an armed Restart or Shut down, else closes | Keyboard-only use works end to end |
| Icons | A pinned app gets its Kiri icon (as on the dock); every other app its theme icon, else Kiri's app icon | The design's twelve drawn tiles are mock content |
| No match | "No apps match “q”." as drawn; an empty category with nothing typed says "No apps in this category." | The design only draws the search case |
| Power buttons | Lock locks the screen (Phase 6; greyed out before it). Restart and Shut down only in the installed session; elsewhere greyed out, "· only in the installed session". The first click turns the button into a red "Restart?" or "Shut down?" (the Danger button) for 3 s; the second runs `systemctl reboot` or `poweroff` | Nothing irreversible on one click; tests can never restart the machine |
| Closed launcher | Unloaded when it closes, like the other popups | Measured: it frees about 19 MiB, and reopening still draws within about 100 ms (`performance.md`) |

Not built: a window "shrinking into" the launcher, or any compositor-side motion (labwc
doesn't animate windows).

## The lock screen and idle (2026-12-07, Phase 6)

**Chosen while the owner was away** (the recommended options, as asked). Not installed into
the real session until the owner has tested the recovery steps (`recovery.md`).

| What | Choice | Why |
|---|---|---|
| Look | As drawn: the desktop's sun, clock and date in the same places (the same scene, scaled the same way), the user's name, the password row, the chips bottom right | Locking looks like the windows went away |
| Password row | Dots in Montserrat ExtraBold with 0.3 em spacing, centred; "PASSWORD" while empty; the line under it 2 px, 4 px while it has the keyboard; the arrow and Enter unlock; Escape empties it. The text caret shows only once something is typed | As drawn; a caret in the middle of the placeholder cut through it |
| Wrong password | "Wrong password" under the row in the clock's black, Noto Sans 13 semibold. After too many tries, PAM's own message or "Too many tries. Wait a few minutes, then try again." | Not in the design. Not red: at most sizes the line lies on the red sun |
| Chips | Battery (only with a battery), Sleep, Restart, Shut down. Restart and Shut down ask twice like the launcher's: the chip turns red and reads "Restart?" for 3 s. Sleep locks, waits until labwc confirms the lock shows everywhere, then suspends. Sleep, Restart and Shut down only in the installed session | Nothing irreversible on one click |
| Left out | The keyboard layout and Accessibility chips, and Switch user | No confirmed source for the layout in Quickshell 0.3.2 or labwc's IPC; no accessibility feature behind the chip; switching users needs the display manager. Backlog B-031 |
| Password check | PAM's `login` service, the same as a TTY login, so this machine's rules (pam_faillock: 3 tries, then 10 minutes) apply | No PAM file of Kiri's own, so nothing in `/etc` changes |
| Crash | The lock is remembered in the state file; a shell that starts while it says locked locks again at once. labwc keeps the screens black and locked in between. A reload keeps "locked" in `PersistentProperties`, so it never fails open; in Quickshell 0.3.2 it ends the shell instead (B-034), so the installed shell doesn't reload on file changes and `scripts/install` restarts it | A crash or reload must never unlock |
| Ways to lock | Super+L, the Lock buttons in the launcher and quick settings, idle, Sleep | |
| Idle | Dim after 5 min, lock after 10, never suspend; each set in `config.json` (`idle.*`, seconds, 0 = off) | Common defaults; suspending on its own is left to the owner to switch on |
| Dimming | A veil in the clock's black at 50 %, fading in over 400 ms, over everything but the lock; any input removes it at once. It takes no input, so the first click still reaches the window under it | Not in the design. No brightness change: DDC is slow and not every screen has it |
| Held off | While a media player plays (MPRIS), while a window is fullscreen, and while an app holds an idle inhibitor: dimming, locking and suspending alike | The roadmap's rule. A game played with a controller may send labwc no input at all, so it must never lock. The cost, raised by the review: a fullscreen window or a player stuck on "playing" left open means the machine never locks itself. Open for the owner to change (dim-only holds) |
| Refused lock | If labwc never confirms the lock within 10 s (another locker holds one, or labwc ends it), the shell gives up, logs an error and shows "Couldn't lock the screen" | labwc 0.20.3 sends no refusal; without this the shell would think the screen was locked |
| Remembered lock | The state file keeps the boot it was locked in; only a shell started in the same boot locks again | Restart or Shut down from the lock screen mustn't make the next login ask twice |
| Password field | Emptied without undo history; Undo and Redo do nothing; read-only (not disabled) while a check runs, so Escape can stop it; a question PAM asks after the password (a one-time code) is shown under the row and the field answers it | No earlier attempt can be brought back; a hung check never traps the user |

Not built: turning the screens off while locked (DPMS), and locking when the lid closes or
something else suspends the machine. Backlog B-032.


## App theming (2026-12-07, Phase 7)

**Chosen with the owner:** Kiri's look in every session (Plasma too), Ghostty as the
terminal, Breeze for every icon Kiri doesn't draw, and GTK built on adw-gtk3. Everything is
generated from the tokens by `scripts/gen-themes`.

| What | Choice | Why |
|---|---|---|
| Where it applies | Every session. `scripts/install` sets KDE's colour scheme and icon theme (`kdeglobals`), the GTK theme, icons and dark preference (`gtk-3.0`/`gtk-4.0` `settings.ini` and GSettings), libadwaita's scheme and accent, and Ghostty's `theme` line. The manifest keeps each old value; `scripts/uninstall` puts it back, unless it was changed after the install | The owner's choice. Plasma's panel, Plasma style, global theme and login screen are untouched; KWin's title bars in Plasma take the scheme's colours |
| KDE colours (`Kiri.colors`) | Window = `panel` (the Files sidebar), View = `popup` (the content), Header = `popup` (the toolbar), Button = `popup` with `hover`, Selection and Tooltip = `ink` with `popup` text, focus = `text`, hover outline = `borderStrong`, inactive text = `inkSoft`, errors = `dangerText` | `design/Window.dc.html` and the shell's own controls |
| States the design doesn't colour | Links, visited links, success and notices use the terminal palette's blue, magenta, green and yellow | Muted hues that already belong to the design; red stays for warnings |
| Disabled and inactive widgets | Breeze Light's own colour effects | The design draws no disabled app widgets |
| Qt and KDE apps outside Plasma | The Kiri session sets `QT_QPA_PLATFORMTHEME=kde` (plasma-integration), so they read `kdeglobals` as in Plasma; the shell's unit unsets it | Without it, Qt apps in labwc fall back to Fusion and Qt's default palette. The shell draws from its tokens and needn't load KDE's libraries |
| Qt 5 | Nothing to do: no Qt 5 is installed. A Qt 5 app would need `plasma5-integration` | |
| GTK 3 and GTK 4 | A `Kiri` theme that imports adw-gtk3 and redefines libadwaita's named colours (`window_bg_color`, `accent_bg_color`, …) with the same roles as the KDE scheme. Set only while adw-gtk3 is installed | Complete and flat, close to the design's look, and maintained upstream. Without its import a GTK theme leaves apps unstyled (found by the review) |
| Firefox | Its tab strip and toolbar take the GTK colours; its own pages (Settings, new tab) are web pages with their own styling | Firefox's limit |
| libadwaita apps | They ignore GTK themes; they get the light scheme (`prefer-light`) and the `slate` accent, the closest of libadwaita's accents to Kiri's ink | libadwaita's limit, not a choice |
| Icons | A `Kiri` icon theme: the five places icons and the text file icon, scalable, saved under freedesktop names. It inherits Breeze (light; `KiriDusk` inherits Breeze Dark), then hicolor. At 16 and 22 px the same drawings are scaled down: a theme's closest size wins over its parent's exact one. Until Phase 9 it also had the design's 11 app icons; since then apps keep their own icons, and the shell shows them in Kiri's skin (ADR 0009) | `design/Icons.dc.html`: "Files are saved with freedesktop names", and "Brands: never copy a logo"; the owner, Phase 9 |
| The knockout | Each icon is one ink rectangle seen through a mask of the drawing, so the glyph is truly cut out and any surface shows through | "Cut out, don't draw on" |
| Left out | The generic file icons (`text-x-generic`, `image-x-generic`, `package-x-generic`): GTK tries every name of a lookup in one theme before its parent, so they would replace Breeze's icon for every kind of text, image and archive file. So the design's Image and Archive icons aren't used | Seen in System Settings with the first version; the file icons found by the review |
| Cursor | `breeze_cursors` at 24 px (tokens `cursorTheme`, `cursorSize`) in the Kiri session, as in Plasma | Not in the design; the pointer looks the same in both sessions |
| Fonts | Unchanged: Plasma already uses Noto Sans; JetBrains Mono is Ghostty's own default; Montserrat stays the shell's | A font in the Ghostty theme would come before the user's own |
| Terminal | Ghostty with a `Kiri` theme: the 16 colours, background, text, cursor and selection from `design/Terminal.dc.html`. The user's own Ghostty settings (font, size, padding) stay; only the `theme` line changes, in whichever of `config.ghostty` and `config` Ghostty reads last with one. Super+Return and "Update now" open Ghostty (and, until Phase 9, the dock's Terminal pin) | |
| In Plasma | Plasma's GTK settings module (kded) reacts to a new colour scheme or icon theme by rewriting GTK's settings itself. It agrees with Kiri's values, but if it changes one after the install, uninstall takes that setting as changed by the user and leaves it; re-applying Breeze Dark in System Settings fixes it | Reasoned, not tested: the tests run without kded |

**The Files window (`design/Window.dc.html`) against Dolphin**, the closest real app. Only
colours, icons and fonts come from Kiri; the rest is Dolphin's and Breeze's:

- The toolbar is Dolphin's: Split, search and the menu instead of the design's segmented
  Icons/Details switch, which Dolphin offers as a drop-down.
- A selected file is filled `ink` with `popup` text by Breeze; the design keeps the tile in
  `appSelection` and puts only the name on an `ink` chip.
- Breeze draws its own corner radii (3 to 4 px) and focus frames, not the design's 6 to 8 px.
- Dolphin's places panel has its own groups (Places, Remote, Recent, Devices). Places with a
  Kiri icon (Home, Documents, Downloads, Pictures, Trash) use it; the others use Breeze's.
- KDE's 10 pt body text is 13.3 px at 96 dpi; the design uses 13 px.

## Phase 9: the dock's pins, the icon skin, Dusk, the main screen and the display layout (2026-12-08)

The owner asked for all five after Phase 8, and chose the answers marked "the owner".

| What | Choice | Why |
|---|---|---|
| Pinned apps | None to begin with: the dock shows the apps with windows open. "Pin to dock" and "Unpin from dock" in an app's right-click menu, for apps with a desktop entry. Pins go at the end, in the state file (`pinnedApps`, at most 30), not the config, which the shell never writes. Config version 2 drops `dock.pinned`, with a warning naming it | The owner. Reordering pins isn't asked for (B-042) |
| App icons | Every app icon the shell draws (dock, launcher, notifications and toasts, tray) is the app's own icon through a duotone skin: its lightness mapped from `iconSkinDark` to `iconSkinLight` through a smooth curve between 0.2 and 0.8, keeping the icon's own shape. Kiri's 11 hand-drawn app icons are gone; a sender's own picture in a notification (a contact photo, album art) is shown as it is | The owner chose "duotone, own shape" and a live shader over a skin made once (ADR 0009, the exception to "no shaders"). The ends are a step in from the surfaces (Kiri: `ink` to `hover`; Dusk: `border` to `text`), so an icon's darkest and lightest parts still show on the dock and popups. The fixed curve can't stretch the contrast of each icon as the prototype did, so a mostly dark icon looks flatter (B-044) |
| Dusk | A dark version of every colour token, approved by the owner on 2026-12-07 (the values are in `Tokens.qml`). The sun red, the danger fill and its text stay. Switched with a "Kiri \| Dusk" segmented row in quick settings, below the power profiles, as the design's theme control (`Controls.dc.html`) without Auto, which isn't designed (B-002). Kept in the state file | The owner chose the place, the palette and the labels |
| Dusk in apps | The same switch runs `kiri-appearance`, which switches the settings Phase 7 set and that still hold Kiri's values: the KDE scheme and icons to `KiriDusk` (Breeze Dark behind them), GTK to `KiriDusk` on adw-gtk3-dark with the dark preference, libadwaita to `prefer-dark`, and labwc's window theme to `KiriDusk` (reloaded at once). Ghostty's line is `light:Kiri,dark:KiriDusk`, so it follows the dark preference itself. A failure shows a toast; the shell switches anyway. It runs again at the start of each session, since Plasma shares those settings | One switch for the whole desktop. Settings the user changed themselves stay |
| The main screen | The only screen with the bar, dock, clock and sun, the popups, launcher, OSD and toasts, and the lock screen's clock, password and chips. The others show the wallpaper colour only, locked too. It's the screen `screens.main` names (a connector or a model), else the leftmost; when it's unplugged, the leftmost left takes over until it's back | The owner: the other screens are "extensions of screen space" |
| Keys on a locked screen without the password | labwc gives the keyboard to one lock surface of its own choosing. A surface without the field passes the keys it gets to the main screen's field (Enter, Escape, Backspace and typed text; not shortcuts). Characters made with a dead key or Compose arrive through the input method, not as keys, so they aren't passed on; a click on the main screen brings the keyboard there (`recovery.md`) | Without it, typing could go nowhere and the session couldn't be unlocked. Tested headless both ways: without the relay, typing on the other screen left it locked |
| What stays on every screen | The wallpaper, the dim before idle lock, the click-catcher that closes a popup, and the share picker's cards (they exist to pick a screen) | |
| Display layout | labwc has no layout setting and KDE's display page needs KWin. kanshi applies a saved layout at login and on hotplug, in the Kiri session only (`kiri-displays.service`); wdisplays arranges; "Save display layout" in the launcher (`kiri-displays save`) keeps one layout per set of monitors, matched by make, model and serial, and writes kanshi's config from them. It never replaces a kanshi config Kiri didn't write. Adaptive sync is left to labwc | The owner's displays couldn't be arranged; kanshi and wdisplays are labwc's own suggestions (`labwc-config(5)`) |
| The login screen | SDDM's greeter, before login, isn't Kiri's and still draws on every screen | A system theme, out of scope (B-043) |

## Phase 10: app logos in Kiri's style (2026-12-08)

| What | Choice | Why |
|---|---|---|
| The design's brand rule | Replaced in `design/Icons.dc.html`: brands keep their logo, drawn in Kiri's style, instead of "never copy a logo, use a metaphor" | The owner: "Steam should look like Steam". A design choice, not a legal one (ADR 0010) |

| How a logo becomes Kiri's | `scripts/kiri-icons` splits the logo into its flat colour parts; with a background plate, the parts unlike the plate are cut out of it, otherwise the parts fall into two colour groups and the smaller is cut out of the larger. Parts along the outline stay ink | The design draws each icon as one ink shape with a glyph knocked out; a logo's own parts play the glyph. Every app's result is on `scripts/icon-sheet`'s sheet, judged by the owner |
| A single-colour logo | Its silhouette is the icon (how "outline"), unless the shape is plain (a filled square or a disc), which gets initials | An outline like Kernel Manager's K is the logo; a plain square says nothing |
| Icons that can't be converted | Initials (one letter at 0.75 of the container's glyph box, two at 0.6, Noto Sans Bold, 700) knocked out of the container for the app's kind: circle for network, media and games, screen for terminals, editors and development, page for documents, tool otherwise | The design's rule 1 picks a container by what the app is; cover art, photos and busy icons can't be reduced to one shape |
| File size | 96 px PNGs, made at 192 px and scaled down | The largest an icon is drawn is the launcher's 48 px tile at scale 2; 128 px (the plan) only cost time |
| No converter | The apps' own icons show, as they are, with one warning and a toast; the shell checks again after a minute, then less often (up to an hour), and converts once it works | More useful than the generic glyph the plan named, and the shell stays usable |
| Configurable per app | config `icons.apps` gives an app its initials, another theme icon, or an SVG/PNG file, converted the same way | Some logos convert roughly (btop, OpenJDK, B-046) |
| What isn't converted | Apps' own windows, the GTK and Qt icon themes, and pictures an app sends (a contact photo in a notification) | The owner chose the shell only; a picture isn't a logo |

## Phase 10b: the owner's follow-ups (2026-12-08)

| What | Choice | Why |
|---|---|---|
| Blurry icons | Converted icons are loaded at their full 96 px and drawn smaller with mipmaps; the apps' own icons at twice their size | An image's load size is in real pixels and an item's size in scaled ones: at scale 1.5 a 40 px icon loaded at 40 was stretched to 60 |
| App icon style | A second segmented control in quick settings, under Kiri/Dusk: "Kiri icons" / "App icons", drawn like the theme switch. Not in the design. Kept in the state file with the config's `icons.style` as it was then; the switch applies until that key changes (also while the shell is off), which hands the choice back to the config | The owner asked for both; a quick-settings switch matches Dusk, the config key suits a set-up kept in files. Keeping the config's value with the switch makes "the later change wins" hold however the shell starts, and a config read that briefly falls back to defaults doesn't lose the switch |
| Saving the display layout | Automatic: once when wdisplays closes (which catches a new refresh rate the shell can't see, and a screen switched on or off there), and 3 s after a screen's position, size or scale changes without wdisplays (wlr-randr). Nothing while wdisplays is open: each save reloads kanshi, which could undo the next change. Without wdisplays, not in the first 15 s after the shell starts or a screen is plugged in or out. A kanshi config of the user's own is left alone, said once in the log. "Save display layout" stays in the launcher | The owner arranged the screens and lost the arrangement at the next login, as the separate save step wasn't obvious. The guard keeps kanshi's or labwc's arrangement at login or on a plug from replacing the user's |
| Where the shell finds kiri-displays | In the real session, next to the installed shell (`shell/../scripts/`), so no new environment variable (and no new login) is needed; test and development sessions get a fake through `KIRI_DISPLAYS` | A nested session must never save its made-up screens over the owner's layout |


## Phase 11a: the owner's upgrades (2026-12-08)

| What | Choice | Why |
|---|---|---|
| Dock indicator | Only the short running bar; the design's tall bar for the focused app is gone | The owner asked for the selected app's indicator to go. The running bar still says which apps are open |
| Menus | One open at a time (`services/Menus.qml`): opening a menu, a bar popup or the launcher closes the open one. A click outside closes it and still reaches what it was aimed at; a click on the tile that opened it only closes it | The owner found menus that stayed open, piled up and jumped to the top left. Qt 6.12 hands clicks on the shell's other windows to an open popup first; accepting them left a stale grab, so they're passed on |
| The desktop's menu | A right-click opens a Kiri menu at the pointer: Open terminal, Arrange displays, Show desktop (Restore windows). A left click does nothing. labwc's root menu (Terminal, Reconfigure, Exit) shows only while the shell is down | The owner asked for the standard dropdown styling and no left-click menu. Exit logged out without asking; logging out is in quick settings and the launcher's session menu |
| labwc's window menu | Kiri's colours, menu width, item padding and separator; items are 33 px against Kiri's 32, and the corners are square | Kiri can't draw it: the title-bar click never reaches the shell. labwc 0.20.3 sizes items from the font's line height (Noto Sans: 1.362 em) and has no corner radius setting |
| System metrics | CPU, RAM, GPU and Disk next to the traffic, label over value in the traffic's type. CPU, RAM and GPU every 2 s, Disk every minute, nothing under a fullscreen window. GPU from amdgpu's `gpu_busy_percent`, else one long-running `nvidia-smi`; a missing source hides its metric. `bar.metrics` picks which show | The owner asked for them. A timer is allowed here: the kernel has no event for load |
| ⋮ (quick settings) | One button in place of volume, brightness, network, display and the hidden-icons arrow; the tray icons are at the top of quick settings. A red dot (6 px) with no network or no sound output; the wheel still changes the volume | The owner asked to merge them. The dot keeps the warnings the bar used to show, in the colour kept for warnings |
| Popup panels | The clipboard and the notification history sit on one filled panel each, with a 1 px border and the popup radius: the clipboard in the popup fill, the history in the panel fill so its cards (in the popup fill) stand out | Their headings were drawn straight over whatever window was behind |
| Clipboard rows | 48 px rows with a 1 px line between: an icon for the kind (text, link, image, other), the text on one line, under it "Text", a link's host, or an image's format, size and bytes; the hover fill, and a remove button on the marked row | The owner found it didn't feel like a list. Image thumbnails aren't drawn: the image icon shows |
| The launcher's keys | The app grid has the keys on open, with the first app highlighted; typing, Backspace, Ctrl+A and Ctrl+V go to the search field, which shows its cursor and dark border meanwhile | The owner wanted the arrows to work at once |
| The session menu | The user's picture and name are a button opening Lock, Log out, Restart, Shut down. Log out asks like Restart, on a red "Log out?" in the footer | The owner asked for it. Logging out closes every app, so it asks first |
| Snapping | Edges and corners as before (halves, quarters, top maximises), the outline after 200 ms instead of 500. Zones: five, full height, picked by pressing Ctrl (or Shift, Alt) during a title-bar drag: left third, left two thirds, middle third, right two thirds, right third, from left to right (labwc takes the zone whose centre is nearest). Super+Shift+Left/Right step through the thirds | The owner chose edges, corners and zones. labwc has no Windows-style layout bar at the top of the screen, and the shell can't see a window being dragged, so zones come from labwc's regions. The centred 60 % zone from the plan was dropped: its centre is the middle third's, so it could never be picked. A Super-drag shows zones once Ctrl is pressed too, as labwc ignores the modifier a move started with |

## Phase 11b: Kiri Settings (2026-12-09)

Built while the owner was away, at their request ("full auto mode"); none of it is in the
design, so every value comes from the launcher's and the controls' tokens.

| What | Choice | Why |
|---|---|---|
| The window | An ordinary window (`FloatingWindow`), 880 × 620, at least 640 × 420, titled "Kiri Settings", app ID `kiri-settings` (the shell's `AppId` pragma), so the dock and Alt+Tab show it by its desktop entry's name and labwc stacks it like any app, never over a fullscreen game. One at a time: opening it again brings it forward, on the page asked for. Escape and Ctrl+W close it | The owner asked for a settings window. A popup would cover windows and hold the keyboard; an ordinary window does neither |
| Layout | The launcher's: a 200 px page list on the left drawn as its categories (the chosen page in ink), then the page on the popup fill: its title (16 px bold), rows parted by 1 px wallpaper lines as quick settings parts its rows, each with a name, a caption line and its control on the right | No new design. The launcher's sidebar is the closest drawn thing to a page list |
| Pages | Network, Bluetooth, Sound, Displays, Appearance, Bar, Notifications, Idle and lock, Clipboard, Updates, About | What `config.json` and quick settings hold, grouped as people look for them |
| Controls | The design's toggle, slider, segmented control and buttons; a new dropdown (`components/Choice.qml`): a secondary button with the design's dropdown chevron, opening a Kiri menu with a radio mark on the chosen entry | Lists of times and durations don't fit a segmented control |
| Choices | Idle: never, 1, 2, 5, 10, 15, 30 min, 1 h. Clipboard: 25 to 750 entries. Updates: every 1, 2, 3, 6, 12 or 24 h. Night light: whole hours, 3000 to 5000 K. A value written into the file by hand is kept and offered as well | Round numbers inside what the config accepts (`services/SettingsModel.js`, tested against the schema) |
| Reset | A plain "Reset" button left of the control, only while the value differs from its default; it removes the key | ADR 0011: the default then follows Kiri's |
| System tools | "Open" buttons for what Kiri doesn't manage itself: Wi-Fi networks (KDE's network settings, or nm-connection-editor), pairing (KDE's Bluetooth settings, or blueman), sound devices (pavucontrol, pwvucontrol or KDE's audio settings), the first one installed. Displays have "Arrange" (wdisplays) | Building them again in the shell is a project of its own; these are installed and work on labwc |
| Ways in | A settings button (the design's settings ring) left of ⋮ in the bar; a ">" at the right edge of the network, Bluetooth, Do Not Disturb and night light tiles, opening their page; "Settings" in the desktop's menu and at the top of the launcher's session menu; Super+I; "Kiri Settings" in the launcher (`session/kiri-settings.desktop`); `qs ipc call settings open PAGE` | The owner asked for the button, the arrows and the menu entries. Opening it closes the popup it was opened from |
