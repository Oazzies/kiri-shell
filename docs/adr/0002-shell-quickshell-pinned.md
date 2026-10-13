# ADR 0002: Quickshell as the shell toolkit, pinned to 0.3.2

- Status: accepted
- Date: 2026-12-06

## Context

The shell needs four things:

- **Surfaces:** layer-shell surfaces on every monitor.
- **System services:** PipeWire, notifications, the system tray, MPRIS, UPower, BlueZ,
  NetworkManager, PAM, the session lock and idle.
- **Async I/O:** asynchronous file and process access.
- **Quick development:** a fast edit-and-reload loop.

It should be written in a declarative UI language, with no C++ unless profiling proves it's
needed. Quickshell is a Qt Quick (QML + JavaScript) toolkit made for desktop shells, and its
API changes between releases.

## Decision

Use **Quickshell**, pinned to **0.3.2**, the version in Arch `extra`.

- The pin is recorded in [dependencies.md](../dependencies.md).
- Any Quickshell type, property or module is checked against
  <https://quickshell.org/docs/v0.3.2/> before use.
- Upgrading Quickshell is its own task, with its own commit.
- No C++ plugins without a profiled bottleneck and a new ADR.

## Consequences

- Every module Greige needs exists in 0.3.2: PanelWindow/WlrLayershell, ToplevelManager,
  WindowManager (ext-workspace), WlSessionLock, Pam, Pipewire, Notifications, SystemTray,
  Mpris, UPower, Bluetooth, Networking, IdleMonitor/IdleInhibitor, FileView, Process,
  LazyLoader and Polkit.
- **No data-control.** Clipboard history needs `wl-clipboard` and `cliphist` (Phase 4).
- **Quickshell's modules are statically linked into `qs`**, so `qmltestrunner` can't load
  them. Logic worth testing lives in plain JS/QML modules with no Quickshell imports. UI
  files and services stay thin around them.
- All Quickshell access goes through `src/services/`, so an API change upstream is fixed in
  one place.
- Hot reload comes free: `qs -p src` watches the files.
- Logs go to stdout and the instance's log file, in the format `LEVEL category: message`.
  Under systemd they land in the journal.
- Arch updates may move ahead of the pin. Because the shell depends on an exact API, the
  installed version is checked by the dev and smoke scripts. A mismatch is reported, not
  ignored.

## Alternatives rejected

- **AGS / Astal (GJS or other languages with GTK4):** works well, but would put a second UI
  toolkit next to the Qt-based shell tooling and adds a JS-on-GTK runtime. Quickshell has more
  of the needed services built in, such as the session lock, PAM, notifications and the tray.
- **eww:** a widget language without the needed services (lock, PAM, notifications). It would
  rely on a lot of polling shell scripts, which breaks the "no work when nothing changes" rule.
- **A custom C++/Qt shell:** the most control, but far more code to maintain for the same
  result.
- **quickshell-git:** tracks upstream HEAD, so the API can change without warning. A pinned
  release is required.
