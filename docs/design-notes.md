# Design notes

The design files in `design/` are the source of truth for visual values. This file records
where they conflict with each other, or leave something open, and what was decided. Every
entry gives the date and who decided.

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
| Window menu, desktop menu | `popup` fill, `borderStrong` outline, `hoverOnPopup` highlight | Same as Greige's own popup menus |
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
- **The pinned apps** map the design's slots to the owner's apps (`config.md`,
  `dock.pinned`). Notes is KWrite and Code is Kate.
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
| The dock's right-click menu | Pointer only (backlog B-013) | The dock never takes the keyboard |

The icons are drawn with Qt Quick Shapes from the design's SVG markup (`theme/IconData.js`)
rather than as SVG images, to save memory (`performance.md`, Phase 2). The shapes match the
SVG rendering within antialiasing.
