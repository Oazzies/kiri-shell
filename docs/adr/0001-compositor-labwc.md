# ADR 0001: labwc as the compositor

- Status: accepted
- Date: 2026-12-06

## Context

Greige is a desktop shell, meaning the panels, dock, launcher and popups. The compositor is
the program that owns the screen and the windows. On Wayland a shell can only do what the
compositor lets it do through protocols. Greige needs four things from the compositor:

- **Floating windows like on Windows.** Windows overlap freely, with no tiling and no
  scrolling.
- **The protocols a separate shell needs:**
  - layer-shell, for panels;
  - foreign-toplevel, so the dock can list windows;
  - ext-workspace;
  - ext-session-lock, for the lock screen;
  - data-control, for clipboard history;
  - idle-notify and idle-inhibit;
  - gamma-control;
  - output-management.
- **Game-friendly display paths:** tearing control, adaptive sync, and direct scanout for
  fullscreen apps.
- **To stay out of the way:** fullscreen windows go above the shell's panels.

Phase 0 checked labwc 0.20.3 (built on wlroots 0.20) against its docs and source. See
[discovery.md](../discovery.md) §2.

## Decision

Use **labwc**, the version packaged by CachyOS/Arch (0.20.3 at the time of writing).

- Configuration lives in the repo under `labwc/` and is installed to `~/.config/labwc` by the
  install script.
- During development labwc runs nested, as a window inside the current desktop.

## Consequences

- Every protocol above is available, confirmed in the source at the `0.20.3` tag.
- labwc hides the top layer on an output whose topmost window is fullscreen. The bar and dock
  therefore never cover a game, provided they use the top layer or a lower one.
- Game settings come from config: `<core><allowTearing>` and `<core><adaptiveSync>`. HDR10
  needs the Vulkan renderer (`<core><hdr>`), which is untested on NVIDIA, so it stays off for
  now.
- **labwc doesn't animate windows.** Opening, closing, minimising into the dock and
  workspace slides can't be built as designed. Only the shell's own surfaces animate.
- Server-side window corners round only at the top of the title bar.
- labwc filters privileged protocols per client, so Phase 1 must allow the shell what it
  uses.
- The package installs a `labwc.desktop` login entry. It's kept out with `NoExtract` until the
  owner asks for a session entry (see discovery.md §5).

## Alternatives rejected

- **KWin (Plasma):** gives third-party shells no protocol to list windows or read the
  clipboard, so a dock and clipboard history aren't possible from outside Plasma.
- **Hyprland, Niri:** tiling and scrolling compositors. Making them float everything works
  against their design.
- **Sway, river:** tiling-first as well.
- **Wayfire:** stacking and animated, but it's a larger plugin-based system whose window
  animations would compete with the shell's motion rules. labwc's small, predictable core is
  preferred for stability.
