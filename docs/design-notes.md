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
