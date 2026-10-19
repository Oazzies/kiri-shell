# Phase 0 discovery

This report checks the planned stack against this machine and against the upstream docs for
the versions that would be installed. It was written on 2026-12-06. Every claim carries a
source and a confidence label:

- **confirmed (docs)**: stated in the official docs for that version.
- **confirmed (source)**: read in the upstream source at that version's tag.
- **local**: seen on this machine.
- **inferred**: follows from confirmed facts but hasn't been run.
- **unconfirmed**: not found, so it isn't relied on.

## 1. Machine inventory

All of this was gathered read-only.

| Item | Found | How |
|---|---|---|
| OS | CachyOS (rolling, `ID_LIKE=arch`) | `/etc/os-release` |
| Kernel | `linux-cachyos` 7.3.7-2 (running); `linux-cachyos-lts` 6.18.66 also installed | `uname -r`, `pacman -Q` |
| GPU | NVIDIA GeForce RTX 4070 SUPER (AD104) | `lspci -k` |
| Driver | `nvidia-open` 620.85.02 (`linux-cachyos-nvidia-open`); `nvidia_drm` `modeset=Y`, `fbdev=Y` | `pacman -Q`, `/sys/module/nvidia_drm/parameters` |
| Monitor 1 | DP-3: 3840×2160 @ 60 Hz, scale 1.45 (≈2649×1490 logical), HDR incapable | `kscreen-doctor -o` |
| Monitor 2 | DP-2: 2560×1440 @ 165 Hz, scale 1, HDR capable (currently off) | `kscreen-doctor -o` |
| VRR | KDE policy "Never" on both outputs. The monitors' VRR capability isn't reported by this tool. | `kscreen-doctor -o` |
| Current session | KDE Plasma 6.8.4, Wayland (`XDG_CURRENT_DESKTOP=KDE`) | env, `loginctl` |
| Login manager | Plasma Login Manager (`plasmalogin.service`); one session entry, `plasma.desktop` | `systemctl`, `/usr/share/wayland-sessions` |
| labwc | not installed; repo: 0.20.3 (`cachyos-extra-v3`, built on wlroots 0.20) | `pacman -Q`/`-Si` |
| Quickshell | not installed; repo: 0.3.2 (`extra` and `cachyos-extra-v3`) | `pacman -Si` |
| uwsm | not installed; repo: 0.27.3 (`extra`) | `pacman -Si` |
| Portals | `xdg-desktop-portal` 1.22.1, `-gtk` 1.15.3, `-kde` 6.8.4 installed; `-wlr` 0.8.4 available | `pacman -Q`/`-Si` |
| Portal routing | `kde-portals.conf`: `default=kde`, `Secret=kwallet`, `Notification=plasmanotify` | `/usr/share/xdg-desktop-portal` |
| Polkit agent | `polkit-kde-agent` 6.8.4 | `pacman -Q` |
| Keyring | KWallet: `ksecretd` owns `org.freedesktop.secrets`; `kwallet-pam` installed; gnome-keyring not installed | `busctl --user` |
| Notification daemon | `plasmashell` owns `org.freedesktop.Notifications`; `org.kde.plasma.Notifications.service` is D-Bus activatable; no dunst, mako or swaync | `busctl --user`, `/usr/share/dbus-1/services` |
| Tray watcher | `kded6` owns `org.kde.StatusNotifierWatcher` | `busctl --user` |
| Fonts | Noto Sans ✓ · Montserrat ✗ · JetBrains Mono ✗ | `fc-list` |
| Qt | 6.12.1; `qmllint`, `qmlformat` and `qmltestrunner` are in `/usr/lib/qt6/bin` (not on `PATH`); `qmlformat` has no `--check` | `pacman -Qo`, `--help` |
| Xwayland | `xorg-xwayland` 24.1.15 installed | `pacman -Q` |
| Network | Ethernet only (`enp4s0`), no Wi-Fi device | `nmcli` |
| Bluetooth | adapter present (`hci0`) | `/sys/class/bluetooth` |
| Battery / backlight | none (desktop with external DP monitors) | `/sys/class/power_supply`, `/sys/class/backlight` |
| Services | PipeWire 1.6.12, WirePlumber 0.5.19, UPower 1.91.5, BlueZ 5.88, NetworkManager 1.58.1, power-profiles-daemon 0.30, pacman-contrib 1.13.1 | `pacman -Q` |
| Dev tools | git 2.56.1, `dbus-run-session`; shellcheck and grim not installed; no AUR helper | `command -v` |

## 2. Stack verification

### labwc 0.20.3 (wlroots 0.20)

Sources:

- labwc(1): <https://labwc.github.io/labwc.1.html>
- labwc-config(5): <https://labwc.github.io/labwc-config.5.html>
- labwc-actions(5): <https://labwc.github.io/labwc-actions.5.html>
- Source at tag `0.20.3`: <https://github.com/labwc/labwc/tree/0.20.3>

| Need | Status | Detail |
|---|---|---|
| layer-shell (panels) | ✓ confirmed (source) | `wlr-layer-shell` created in `src/server.c` |
| foreign-toplevel (dock/taskbar) | ✓ confirmed (source) | both `wlr-foreign-toplevel-management` and `ext-foreign-toplevel-list` |
| ext-workspace | ✓ confirmed (source) | `ext-workspace-v1` (version 1), `src/workspaces.c` |
| ext-session-lock | ✓ confirmed (source) | `src/session-lock.c`. If the lock client crashes, the screen stays locked (black) until a new locker connects, so it fails safe. |
| data-control (clipboard) | ✓ confirmed (source) | both `wlr-data-control` and `ext-data-control` |
| tearing control | ✓ confirmed (docs) | `<core><allowTearing>`: `no` / `yes` / `fullscreen` / `fullscreenForced` |
| adaptive sync | ✓ confirmed (docs) | `<core><adaptiveSync>`: `no` / `yes` / `fullscreen` |
| HDR | ✓ with conditions, confirmed (docs/NEWS) | HDR10 since 0.20.0, **only with the Vulkan renderer**, `<core><hdr>`, default off. `color-management-v1` is created only if the renderer supports colour transforms. DP-2 is HDR capable. The Vulkan renderer on NVIDIA is **untested** here. |
| gamma control (night light) | ✓ confirmed (source) | `wlr-gamma-control`; needs a client such as wlsunset or gammastep |
| output management (display config) | ✓ confirmed (source) | `wlr-output-management`; needs a client (wlr-randr) |
| idle notify / idle inhibit | ✓ confirmed (source) | `ext-idle-notify`, `idle-inhibit` |
| Super alone opens the launcher | ✓ confirmed (docs) | `<keybind key="Super_L" onRelease="yes">` |
| "Show desktop" button | ✓ confirmed (docs) | `ToggleShowDesktop` action since 0.20.0 (default `W-d`) |
| Privileged protocol filtering | ⚠ confirmed (source) | labwc filters privileged protocols per client (`allowed_interfaces`). Phase 1 must check that the shell is allowed what it uses. |
| Window animations | ✗ confirmed (source) | none; labwc's stated philosophy prefers predictability over animation (see §4) |
| Fullscreen above panels | ✓ confirmed (source) | `desktop_update_top_layer_visibility()` hides the whole **top** layer on an output whose topmost window is fullscreen. **Overlay** stays visible above fullscreen. So bar, dock and popups use Top (or lower), and only the lock screen (session-lock, above everything) covers fullscreen. Z-order: session-lock > OSD > menus > layer popups > overlay > top > X11 unmanaged > xdg popups > windows > bottom > background. |
| Window theme | ✓ confirmed (docs/source) | `border.width`, `window.{active,inactive}.border.color`. Title bar height = max(font height, `window.button.height`) + 2×`window.titlebar.padding.height`. `window.label.text.justify: center`. `<titlebar><layout>icon:iconify,max,close</layout>` (the default) puts the app icon on the left. Per-button SVGs with `_hover` variants. |
| Package side effects | confirmed (Arch file lists) | labwc ships `labwc.desktop` (**login-screen entry**), `labwc-session.target` (user unit) and `labwc-portals.conf` (`default=wlr;*`, so FileChooser falls through to gtk). No D-Bus services. |

**Running nested safely** (all confirmed from docs and source):

- On startup labwc pushes `WAYLAND_DISPLAY`, `XDG_CURRENT_DESKTOP`, `XCURSOR_*`,
  `XDG_SESSION_TYPE`, `LABWC_PID` and `LABWC_VER` into `systemctl --user` and the D-Bus
  activation environment. It removes them again on exit.
- It does this **only when a DRM backend exists**, so a nested labwc skips it.
- `LABWC_UPDATE_ACTIVATION_ENV=0` forces the skip. The dev scripts set it anyway as a second
  safeguard. Source: `src/config/session.c` at 0.20.3.
- Flags: `-C <dir>` (config dir), `-s <cmd>` (startup command), `-S <cmd>` (session
  command: labwc exits when it exits), `-t <title>` (nested window title).
- `WLR_WL_OUTPUTS=N` gives N nested outputs (labwc(1) gives this example), which is how
  multi-monitor gets tested.
- `WLR_BACKENDS=headless` with `WLR_HEADLESS_OUTPUTS=N` should work, because labwc uses
  `wlr_backend_autocreate()`. That is **inferred**, and the smoke test settles it. wlroots
  env vars:
  <https://sources.debian.org/data/main/w/wlroots/0.20.2-1/docs/env_vars.md>

### Quickshell 0.3.2

Sources:

- Docs: <https://quickshell.org/docs/v0.3.2/>
- Source mirror at `v0.3.2`: <https://github.com/quickshell-mirror/quickshell/tree/v0.3.2>

| Need | Status | Type / module |
|---|---|---|
| Layer-shell windows | ✓ confirmed (docs) | `PanelWindow` (Quickshell), `WlrLayershell` (Quickshell.Wayland) |
| Per-monitor windows | ✓ confirmed (docs) | `Variants` over `Quickshell.screens` |
| Toplevels (dock) | ✓ confirmed (docs) | `ToplevelManager`, `Toplevel` (Quickshell.Wayland) |
| Workspaces | ✓ confirmed (docs) | `Quickshell.WindowManager` (`WindowManager`, `Windowset`, …): "only supports the ext-workspace-v1 wayland protocol", which labwc has |
| Session lock | ✓ confirmed (docs) | `WlSessionLock`, `WlSessionLockSurface` |
| PAM | ✓ confirmed (docs) | `Quickshell.Services.Pam` |
| PipeWire | ✓ confirmed (docs) | `Quickshell.Services.Pipewire` |
| Notifications server | ✓ confirmed (docs) | `Quickshell.Services.Notifications` |
| System tray | ✓ confirmed (docs) | `Quickshell.Services.SystemTray` |
| MPRIS | ✓ confirmed (docs) | `Quickshell.Services.Mpris` |
| UPower | ✓ confirmed (docs) | `Quickshell.Services.UPower` |
| Bluetooth | ✓ confirmed (docs) | `Quickshell.Bluetooth` (BlueZ over D-Bus) |
| Networking | ✓ confirmed (docs) | `Quickshell.Networking` (NetworkManager only, which is what's installed) |
| Idle | ✓ confirmed (docs) | `IdleMonitor`, `IdleInhibitor` (Quickshell.Wayland) |
| Polkit | ✓ confirmed (docs) | `Quickshell.Services.Polkit` (see §3) |
| Clipboard history | ✗ confirmed (docs) | no data-control support. `Quickshell.clipboardText` is "empty unless a quickshell window is focused". Needs `wl-clipboard` + `cliphist`. |
| Async I/O | ✓ confirmed (docs) | `FileView`, `Process` (Quickshell.Io), `LazyLoader` |

Tooling facts:

- `qs -p <file|dir>` runs a config from any path. Hot reload is on by default
  (`Quickshell.watchFiles`). Confirmed from source (`src/launch/parsecommand.cpp`) and docs.
- **Unit tests can't import Quickshell types.** All modules are statically linked into `qs`
  (BUILD.md), and the package ships only `qmldir` and `.qmltypes` files for editor tooling
  under `/usr/lib/qt6/qml/Quickshell`. So testable logic lives in plain JS/QML that doesn't
  import Quickshell, and `qmltestrunner` runs it. Confirmed from source and the package
  file list.
- **Logs go to stdout**, plus log files in the instance's runtime directory. Quickshell
  installs its own message handler, and `QT_LOGGING_RULES` applies to our `greige.*`
  categories. Confirmed from source (`src/core/logging.cpp`). The QML `LoggingCategory`
  type comes from QtQml and is **inferred** to work inside `qs`. Step 7 tests it.
- **Log format:** `<LEVEL> <category>: <message>`, where the level is ` DEBUG`, `  INFO`,
  `  WARN`, ` ERROR` (Qt's *critical*) or ` FATAL`. The smoke test fails on
  `WARN`/`ERROR`/`FATAL`. Confirmed from source.
- **Entry point and modules:**
  - The entry point is `shell.qml`. `qs -p <dir>` loads `<dir>/shell.qml`.
  - Quickshell generates a `qs.<path>` module for every subfolder, so `import qs.services`
    works with no hand-written `qmldir`. Singletons use `pragma Singleton` with a
    `Singleton {}` root.
  - Paths: `Quickshell.env()`, plus `stateDir`/`cacheDir`/`dataDir` and `statePath()`
    and friends.
  - Confirmed from docs and source (`src/core/scan.cpp`, `qmlglobal.hpp`).
- **Bar API:**
  - `PanelWindow` has `anchors`, `exclusiveZone`, `exclusionMode`, `aboveWindows` and
    `focusable` (default false).
  - `WlrLayershell.layer` takes `WlrLayer.{Background,Bottom,Top,Overlay}`.
  - `WlrLayershell.keyboardFocus` takes `WlrKeyboardFocus.{None,Exclusive,OnDemand}` and
    defaults to None.
  - `Variants { model: Quickshell.screens }` creates and destroys a window per screen as
    monitors come and go.
  - `FileView` has `watchChanges`, `fileChanged()`, `loaded()` and
    `loadFailed(FileViewError)` (`FileNotFound`, `PermissionDenied`, …).
  - Confirmed from source.

### uwsm 0.27.3

Sources: <https://github.com/Vladimir-csp/uwsm> (README) and `uwsm-plugins/labwc.sh` at
`v0.27.3`.

- ✓ labwc is a built-in plugin (confirmed, source). The plugin:
  - adds `wlroots` to `XDG_CURRENT_DESKTOP`;
  - sets `XWAYLAND=true`;
  - turns a reload into SIGHUP, which makes labwc reload its config;
  - exports `LABWC_PID`, `XCURSOR_*` and labwc's `environment` file through
    `uwsm finalize`.
- `uwsm finalize` is optional with labwc, because labwc exports `WAYLAND_DISPLAY` itself on
  DRM.
- Caveat (README): never exit through the compositor's own exit or by killing it. Use
  `uwsm stop`.
- **Not used nested.** uwsm would start units in the KDE session's own systemd user manager.
  It is tested only in a real session, with the owner's go (Phase 1).

## 3. Gaps and how each is handled

| Gap | Impact | Proposal |
|---|---|---|
| gnome-keyring would clash with KWallet | Both claim `org.freedesktop.secrets`; this could break secrets in the Plasma fallback | **Decided:** use KWallet in both sessions (ADR 0005). Portal `Secret=kwallet`. |
| Tearing, VRR, HDR and direct scanout can't be tested nested | The game-safety settings can only be checked in a real session on NVIDIA | Configure in Phase 1. Test once in a real session after Phase 1, only with the owner's go and with TTY recovery documented first. |
| HDR needs labwc's Vulkan renderer | Unproven on NVIDIA; could destabilise the session | `<hdr>` off by default. An optional experiment later. |
| Plasma's notification service is D-Bus activatable | In a Greige session, a notification sent before the shell starts could start Plasma's daemon | **Resolved in Phase 1 (§7):** the activation file only runs `plasma_waitforname`, which starts nothing. No shadowing needed. |
| Quickshell has no clipboard history | The clipboard button needs an external tool | `wl-clipboard` + `cliphist` (optional package, Phase 4) |
| Night light | Needs a gamma client | `wlsunset` or `gammastep` (optional, owner picks in Phase 4) |
| Display configuration button | Needs an output-management client | `wlr-randr` (optional, Phase 4) |
| Brightness on external monitors | No backlight; DDC/CI needs `ddcutil`, `i2c-dev` and group permissions (system changes) | **Decided:** optional; the widget hides when there's no backend (fail-soft). Decided in Phase 4. |
| Polkit agent | The stack names a standalone agent | Use the installed `polkit-kde-agent`, so nothing new is installed. Quickshell's Polkit module could later replace it with an agent drawn in the design's style; that would need a new ADR. |
| labwc protocol filtering | The shell could be denied privileged protocols | **Resolved in Phase 1 (§7):** nothing to configure. |
| **Installing `labwc` adds a login-screen entry** | The package ships `/usr/share/wayland-sessions/labwc.desktop` (plain labwc, no shell). This clashes with the rule "no session entry on the login screen unless the owner asks". | Owner decides before installing (see §5) |
| uwsm ships `fumon.service` with a user preset | A failed-units monitor. Presets apply only on `systemctl --user preset`, which Arch doesn't run automatically. | Nothing to do; noted |
| FileView has no "malformed" error | It reports only I/O errors (`FileViewError`) | The config loader parses JSON itself and never throws (already planned) |

## 4. Design elements that can't be built as drawn

| Design element | Why | Proposed alternative |
|---|---|---|
| Window open/close scale + fade (Motion, 280 ms) | labwc has no window animations | None for windows. Shell surfaces (popups, launcher, notifications) still animate as drawn. |
| Minimise "shrinks into its icon" (320 ms) | needs the compositor | Instant minimise. The dock indicator changes state with its own 120 ms motion. |
| Workspace switch slide (400 ms) | needs the compositor | Instant switch. Optionally a short OSD showing the workspace number in the design's style. |
| Window corners r10 (Window, Terminal) | `<theme><cornerRadius>` rounds **only the title bar's top corners**; bottom corners are always square, and maximised or tiled windows are square (confirmed, `src/theme.c` at 0.20.3) | Top corners at 10, bottom square |
| Circular 20 px title buttons at the right edge | labwc clips the outermost button to the corner arc (`round_*_corner_button`) | SVG buttons (`close-active.svg`, `close_hover-active.svg` for the red hover). Enough `window.titlebar.padding.width` that the circle clears the arc. **Checked in Phase 1:** with 12 px padding the close circle is drawn whole. |
| Files window interior (Window.dc.html) | app interiors belong to GTK/Qt | Approximated through generated GTK/Qt themes (Phase 7). Exact match isn't possible. |
| "Switch user" chip on the lock screen | ext-session-lock locks one session; switching needs the display manager | Hide it, or hand off to Plasma Login Manager if it offers a switch-user call (to check in Phase 6) |
| Keyboard-layout chip on the lock screen | no confirmed source of the active layout name for a client | Unconfirmed; Phase 6 investigates, otherwise hidden |
| Battery "87%" (quick settings, lock screen) | desktop, no battery | Hidden when UPower reports no battery (fail-soft) |
| Wi-Fi tile | Ethernet-only machine | The tile shows the active connection ("Ethernet · connected") with the same visuals; Wi-Fi appears when present |
| Brightness slider | external DP monitors | Hidden unless a backend exists (decision above) |
| Night light tile / dock "Night mode" | needs a gamma tool | Greyed out until the optional tool is installed |
| "Update now" (notification) | the shell never runs root commands | Opens a terminal running `sudo pacman -Syu`, so the user types their password there |
| Theme radio "Greige / Dusk / Auto" (Controls) | Dusk and Auto aren't designed | Only Greige for now; the others go in the backlog |
| Layouts drawn at 1920×1080 | the owner's screens are ≈2649×1490 and 2560×1440 logical | Phase 3 proposes a scaling rule (for example, sun and clock positioned relative to screen size) for approval |
| KWin effect notes (Motion) | apply to KDE, not labwc | Not applicable |
| Design export runtime | pages reference `./support.js`, which isn't in the export, so they don't open in a browser | Values are read from the HTML source. A fresh export with its runtime is only needed for viewing. |

## 5. Packages

Everything comes from the official or CachyOS repos, so no AUR is needed. None of these
change the Plasma session's behaviour: Plasma's portal config routes to `kde` by default, and
the new fonts are only used when an app asks for them. Versions are as available on
2026-12-06.

### Required

"Phase" says when each package is first needed.

| Package | Version | Repo | Phase | Why |
|---|---|---|---|---|
| `labwc` | 0.20.3 | cachyos-extra-v3 | 0 | The compositor. Runs nested for development. |
| `quickshell` | 0.3.2 | extra / cachyos-extra-v3 | 0 | The shell runtime (`qs`). Pulls in `qt6-wayland`, `cpptrace` and `jemalloc`. |
| `shellcheck` | 0.11.0 | extra | 0 | Lints every shell script; `scripts/check` and the pre-commit hook need it. |
| `grim` | 1.5.0 | cachyos-extra-v3 | 0 | Screenshots of the nested session for visual checks against the design. |
| `ttf-montserrat` | 9.000 | extra | 0 | Design font for big moments (clock, headings). Tokens reference it from day one. |
| `ttf-jetbrains-mono` | 2.304 | extra | 7 | Design font for the terminal. |
| `uwsm` | 0.27.3 | extra | 1 | Runs labwc as a systemd user session, so the shell is a user service with restart and journal logging. |
| `xdg-desktop-portal-wlr` | 0.8.4 | cachyos-extra-v3 | 1 | Screen sharing and screenshots under labwc. Plasma is unaffected: `kde-portals.conf` routes to `kde`. |

Already installed and reused: `xdg-desktop-portal-gtk` (file pickers), `polkit-kde-agent`
(polkit agent), KWallet (keyring, ADR 0005), `xorg-xwayland`, `pacman-contrib`
(`checkupdates`), PipeWire, UPower, BlueZ, NetworkManager and power-profiles-daemon.

### Optional (decided in the phase that needs them)

| Package | Phase | Why |
|---|---|---|
| `wl-clipboard` + `cliphist` | 4 | Clipboard history, because Quickshell has no data-control |
| `wlr-randr` | 4 | The "Display configuration" button |
| `wlsunset` *or* `gammastep` | 4 | Night light (wlr-gamma-control) |
| `ddcutil` | 4 | Brightness on the external DP monitors. Also needs `i2c-dev` and i2c group access, which are system changes. |

### Not installed

`gnome-keyring` (KWallet instead, see ADR 0005), and any other notification daemon (the shell
is the notification server).

### ⚠ Owner decision before installing: the labwc login-screen entry

`labwc` ships `/usr/share/wayland-sessions/labwc.desktop`, so Plasma Login Manager will list
a "labwc" session. Picking it starts plain labwc with no shell. That isn't harmful (exit
through the right-click desktop menu), but it breaks the rule that no session entry appears
without the owner asking. The options:

1. **Keep the entry out (recommended).** Before installing, add this line to the `[options]`
   section of `/etc/pacman.conf` (the owner makes this system change):
   ```
   NoExtract = usr/share/wayland-sessions/labwc.desktop
   ```
   The line keeps upgrades from bringing the entry back. A proper Greige session entry is
   added later through uwsm, when the owner asks for it.
2. **Accept the entry.** Install normally; the owner explicitly allows the plain "labwc"
   entry.

### Install command (for the owner to run)

```
sudo pacman -S --needed labwc quickshell shellcheck grim ttf-montserrat ttf-jetbrains-mono uwsm xdg-desktop-portal-wlr
```

Phase 0 needs only the first five. The last three can wait until Phase 1.

## 6. After installing (2026-12-06)

Installed from `cachyos-extra-v3`: `labwc 0.20.3-2.1` and `quickshell 0.3.2-1.1`, plus the
other required packages. `NoExtract` kept `labwc.desktop` out, so
`/usr/share/wayland-sessions/` still holds only `plasma.desktop`.

Findings from the first runs (all local, all reproduced):

| Finding | Handling |
|---|---|
| `qs` warns: "Quickshell was built against Qt 6.12.0 but the system has updated to Qt 6.12.1 without rebuilding the package. This is likely to cause crashes". Both repo builds predate Qt 6.12.1. | **Resolved 2026-12-06:** rebuilt locally against Qt 6.12.1 (`dependencies.md`). The warning is gone, and the smoke test tolerates no warnings. |
| `labwc -s/-S` splits its command into words itself, with no shell. A `>` redirect reaches `qs` as an argument. | Scripts pass a wrapper (`scripts/lib/session.sh`) instead of shell syntax |
| On the private dev D-Bus bus, Qt's portal registration starts fresh portal backends (kde, gtk, kwallet) and logs "Failed to register with host portal … Connection already associated with an application ID". | `QT_NO_XDG_DESKTOP_PORTAL=1` for nested and headless runs: no activations, no warning. The flag was found in the installed `libQt6Gui` and its effect tested. |
| Killing labwc before `qs` makes `qs` reconnect to a placeholder screen and warn | Scripts stop `qs` first (`labwc -S`, so labwc exits after the shell) |
| `WLR_BACKENDS=headless` works on this NVIDIA machine, and the shell renders through NVIDIA EGL | The smoke test and measurements run headless: no window, deterministic outputs |
| `qmllint` can't see the `qs.*` modules, because Quickshell synthesises their qmldirs at run time, and its tooling tree leaves out JS imports (B-006) | `scripts/check` lints a temporary copy with qmldirs generated by the same rule as `src/core/scan.cpp` |
| `PanelWindow` is uncreatable in Quickshell's tooling types (the Wayland implementation is chosen at run time). The docs say to use `PanelWindow`, not `WlrLayershell` on its own. | One `qmllint disable uncreatable-type` on that line in `Bar.qml`, with the reason |
| Editing a `.js` file doesn't hot-reload; editing a `.qml` file does | Backlog **B-006** |
| Quickshell enables its editor tooling only if `src/.qmlls.ini` exists | `scripts/dev` creates it; it's git-ignored (machine-specific symlink) |

## 7. Phase 1 findings (2026-12-06)

What building the session and the window theme turned up, beyond §2:

| Finding | Detail | Handled by |
|---|---|---|
| **labwc font sizes are in points, not pixels** | labwc-config(5) says pixels, but `src/common/font.c` passes the size to `pango_font_description_set_size(size * PANGO_SCALE)`, which is points. A size of 13 gave a 43 px title bar instead of 38. **Only whole points:** `src/config/rcxml.c` reads the size with `atoi()` into an `int`, so 9.75 is silently cut to 9. | `scripts/gen-labwc` derives `fontSize*Pt` = px × 72 / 96 from each font token, rounded to the nearest whole point: the design's 13 px becomes 10 pt, which is 13.3 px. Checked on screen: the title text is 10/9 as wide as the truncated 9 pt version. Worth reporting upstream as a man page fix. |
| **Privileged protocols are open by default** | labwc restricts layer-shell, foreign-toplevel, session-lock, data-control and the rest only when `rc.xml` has a `<privilegedInterfaces>` block. Without one, every non-sandboxed client gets them. | Nothing to configure. If a block is ever added, the shell's protocols must be listed in it. |
| **Plasma's notification activation file starts nothing** | `org.kde.plasma.Notifications.service` runs only `plasma_waitforname`. | No shadow file needed (§3). |
| **GTK apps draw their own title bars** | GTK 3/4 apps use client-side decorations, so the Greige window theme only shows on Qt and X11 apps (and on GTK apps that ask for server-side decorations). | The GTK theme (Phase 7) styles their header bars to match. |
| **No line under the title bar** | `Window.dc.html` draws a 1 px line between title bar and content. labwc has no theme key for it. | Not drawn; recorded in `design-notes.md`. |
| **The app icon sits a little further in** | labwc centres the app icon in a button-sized (20 px) slot, so it starts a few pixels further from the left edge than the design's 14 px icon at 12 px. | Accepted; no labwc option changes it. |
| **`qs ipc` only sees instances on its own Wayland display** | Looking an instance up by config path filters by `WAYLAND_DISPLAY` (`--any-display` turns that off). A call from outside the session finds nothing. | labwc keybinds run inside the session, so they match. `scripts/smoke` sets the session's display for its IPC check. |
| **XDG autostart entries in a uwsm session** | uwsm runs `/etc/xdg/autostart` through systemd's generator. Under labwc, `kdeconnectd`, `arch-update-tray`, the limine notifiers and `xdg-user-dirs` start. The KDE polkit agent (`OnlyShowIn=KDE`) and `pam_kwallet_init` (`X-systemd-skip`) don't. | `greige-session.target` pulls in Plasma's polkit and KWallet units directly (ADR 0006). |
| **`uwsm check may-start` guards against a running Plasma** | It fails while a compositor or `graphical-session*` target is active, which is exactly the shared-manager case. | Step 3 of the real-session procedure (`recovery.md`). |
| **A Super tap can follow a mouse action** | The Super key's bind fires on release unless another key, or a mouse binding, ran in between: `actions_run()` cancels pending release binds (`src/action.c`, `src/input/keyboard.c` in 0.20.3). labwc's default Super+Left and Super+Right click and drag on a window are mouse bindings, so they cancel it. Super with a scroll, a middle click, or a click on the desktop or bar has no binding, so releasing Super afterwards still opens the launcher. Source reading only; `wtype` can't send mouse input. | Accepted for now; backlog B-012 revisits it when the launcher exists (Phase 5). |
