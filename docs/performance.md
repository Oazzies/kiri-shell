# Performance

Budgets are set from measurements. Every phase re-measures with the same method and reports
the change in its handover.

## Method

Run `scripts/measure` (defaults: 10 start-up runs, a 60 s idle window, 2 outputs) on a clean
tree. It starts the shell from `src/` in a **headless** labwc: no window and no real display,
on a private D-Bus bus, with no user config. Every phase measures under the same conditions.

| Metric | How |
|---|---|
| Start-up | Time from just before `qs` is executed (`scripts/lib/session.sh`) to its `kiri.shell: started` log line (`qs --log-times`, millisecond resolution). Median of 10 fresh runs. |
| Idle CPU | `utime + stime` of the `qs` process from `/proc/PID/stat`, over 60 s, starting 10 s after start-up. Resolution: 1 clock tick (10 ms), so "0" means under 10 ms per minute. |
| Wake-ups | Voluntary plus involuntary context switches per second, summed over **all threads** of `qs` (`/proc/PID/task/*/status`; the process-level file counts only the main thread), over the same window. Threads that start or exit during the window are skipped. This is a proxy for timers and polling. |
| Memory | `VmRSS` (`/proc/PID/status`) and `Pss` (`/proc/PID/smaps_rollup`) at the end of the idle window. PSS shares shared libraries fairly between processes, so it's the better number to compare. RSS counts the NVIDIA GL libraries in full. |

The shell runs as a single process (`qs`). The compositor's own cost isn't included. Raw
results are appended to `.dev/measure/results.txt`, which isn't committed.

**What headless doesn't capture:** real-display composition, and GPU time in labwc. Numbers
in a real session will differ; they'll be measured separately once a real session is allowed
(Phase 1).

## Phase 0 baseline (2026-12-06, commit f0f1d08)

Machine: RTX 4070 SUPER (nvidia-open 620.85.02), kernel 7.3.7-2-cachyos, Quickshell 0.3.2
(local rebuild against Qt 6.12.1, see `dependencies.md`), labwc 0.20.3 with wlroots 0.20.2. Headless, 2 outputs, client GL:
NVIDIA EGL. Shell contents: the tokens, config service and logging, plus an empty top bar on
each output.

| Metric | Value |
|---|---|
| Start-up (median of 10) | **113 ms** (min 109, max 118) |
| Idle CPU over 60 s | **0.000 %** (0 ms of CPU time) |
| Wake-ups | **0.00 /s** (no context switches on any thread in 60 s) |
| Threads | 9 |
| VmRSS | 227 MiB |
| Pss | **109 MiB** |

**Reading these numbers:**

- Idle is truly idle. No timer or animation runs, as the "no work when nothing changes" rule
  requires. Later phases must keep idle CPU at about 0 %. A clock ticking each minute will
  show up as a small, explainable number of wake-ups.
- Most of the memory is a fixed cost: Qt Quick, the scene graph and NVIDIA's EGL driver
  libraries, not Kiri's code. Later phases report the change against 109 MiB PSS.
- Run-to-run noise seen so far: start-up ±5 ms on the median, PSS ±2 MiB. Idle CPU sometimes
  reads one clock tick (10 ms per 60 s), with no wake-ups. Repeat runs read 0, so this is the
  limit of the method's resolution.
- Re-measured after the Quickshell rebuild (2026-12-06): start-up 113 ms, PSS 109 MiB, idle
  0 %. No change.

## Phase 1 (2026-12-06)

The window theme, keybinds, session units, portals and install scripts don't run inside the
shell. The only runtime change is the launcher's IPC handler (`src/launcher/LauncherIpc.qml`).

| Metric | Phase 0 baseline | Phase 1 (commit `311a314`) |
|---|---|---|
| Start-up (median of 10) | 113 ms | 125 ms (min 122, max 135) |
| Idle CPU over 60 s | 0.000 % | 0.000 % |
| Wake-ups | 0.00 /s | 0.00 /s |
| Threads | 9 | 9 |
| Pss | 109 MiB | 104 MiB |

**The start-up difference is the machine, not Phase 1.** Same conditions, 15 runs each, same
hour:

- the commit before any Phase 1 change (`a7be313`): **127 ms**;
- Phase 1 as committed: **126–129 ms**;
- Phase 1 without the IPC handler: **127 ms**.

The day's machine state moved every build by about 13 ms, beyond the ±5 ms noise noted
above. Phase 1 adds nothing measurable. Comparisons across days must re-measure the previous
commit in the same session; a single number from another day isn't enough. PSS is 5 MiB lower,
just outside the ±2 MiB noise. Nothing in Phase 1 explains a drop, so it's treated as noise
until a later run repeats it.

## Phase 2 (2026-12-06)

Phase 2 adds the controls, the icon set, the clock, the status area, the apps and windows
services, and a dock per output. Measured in one session, Phase 1 against Phase 2, because
start-up moved by up to 50 ms between sessions on this day:

| Metric | Phase 1 (`93911ee`) | Phase 2, SVG images (`dcb1673`) | Phase 2 (`ddadf52`) |
|---|---|---|---|
| Start-up (median of 10) | 171 ms (min 161, max 178) | 294 ms | 296 ms (min 289, max 308) |
| Idle CPU over 60 s | 0.000 % | 0.000 % | 0.033 % (20 ms of CPU time) |
| Wake-ups | 0.00 /s | 0.25 /s | 0.55 /s |
| Threads | 9 | 12 | 11 |
| VmRSS | 227 MiB | 316 MiB | 281 MiB |
| Pss | 110 MiB | 177 MiB | **153 MiB** |

**Fixed during the phase: icons as SVG images cost about 25 MiB.** The first icons were an
`Image` of an inline SVG (`data:` URL). With no file name to go by, Qt probes every installed
image-format plugin to guess the format. On this machine that loads about 30 codec plugins
(KDE's kimageformats: AVIF, JPEG XL, OpenEXR, RAW, PDF and more) and their libraries, and
starts an image-reader thread. It also allocates Qt Quick's texture atlas in the GPU driver.
`Icon.qml` now draws the same path data with Qt Quick Shapes (the curve renderer), which loads
no image plugins and needs no textures. Two clock icons cost about 3 MiB as shapes and
22–25 MiB as images (measured against the same build with no icons). Start-up didn't change
(294 vs 296 ms). The rendering matches within antialiasing, apart from where the settings
ring's dash pattern closes (under a pixel).

**Where the rest goes.** PSS at 15 s after start, in variants of `ddadf52`:

- Without the docks: about 127 MiB. That's about 17 MiB over Phase 1, for the bar's text,
  icons and widgets, Qt Quick Shapes, and the services.
- With the apps service but no dock windows: under 1 MiB more. Scanning the installed apps'
  desktop files is cheap.
- The two dock windows: about 27 MiB. Nearly all of it is per-window rendering state. Qt's
  default threaded render loop gives each window its own render thread and GL context (4
  instead of 2), and NVIDIA's driver reserves memory per context.

  With `QSG_RENDER_LOOP=basic`, all windows render from the main thread with a shared
  context: 126 MiB and 7 threads for the same shell. That changes how every surface renders,
  so it's an open decision, not a fix (backlog B-014).

**Start-up**, from a separate run in the same session:

| Build | Start-up | Change |
|---|---|---|
| Phase 1 | 194 ms | |
| Plus the bar's contents | 262 ms | +68 ms |
| Plus the apps service | 287 ms | +25 ms |
| Plus the dock windows | 288 ms | +1 ms |

The bar's share is mostly first use: Phase 1's bar drew no text and no shapes, so it never
loaded fonts or the Shapes module. The apps service's 25 ms is the first scan of the desktop
files. All of this is once per start, about a tenth of a second.

**Idle stays event-driven.** A 60 s window always contains one minute boundary, so the clock
updates once in it. That redraws both bars, which accounts for the 20 ms of CPU and the
wake-ups. No timer or animation runs otherwise.

## Phase 3 (2026-12-06)

Phase 3 adds a desktop window per output: the wallpaper, the sun, and the big clock with its
date line, whose changed digits roll for 400 ms on the minute. Measured in one session, the
last Phase 2 commit against Phase 3:

| Metric | Phase 2 (`a0ebf9d`) | Phase 3 (`ce69311`) |
|---|---|---|
| Start-up (median of 10) | 163 ms (min 156, max 181) | 182 ms (min 166, max 325) |
| Idle CPU over 60 s | 0.000 % | 0.100 % (60 ms of CPU time) |
| Wake-ups | 0.40 /s | 15.13 /s |
| Threads | 11 | 13 |
| VmRSS | 280 MiB | 342 MiB |
| Pss | 165 MiB | **206 MiB** |

Start-up varies a lot between sessions: Phase 2 measured 296 ms earlier the same day and
163 ms here. Only numbers from one session compare.

**Idle CPU and wake-ups all come from the minute's roll.** Sampled every second over 70 s:
zero context switches between minutes, then about 1,470 in the second after the minute
changes, while both desktops animate their digits for 400 ms. Phase 2's bar clock accounts
for about 24 of those. The roll is the design's ("Clock minute"), runs once a minute, and is
skipped under a fullscreen window. On a high-refresh monitor it draws more frames, so it
will cost proportionally more there. That's unmeasured.

**Memory.** PSS 3 s after start, in variants of `ce69311`, two runs each:

- Without the desktop windows: 168 MiB.
- Desktop windows with only the wallpaper and sun: 193 MiB, so about 25 MiB for two windows.
  As with the docks, that's per-window render state: a render thread and GL context each
  (backlog B-014).
- With the clock and date: 199 MiB, so about 5 MiB for Montserrat and the curve-rendered
  text.

At the end of the 60 s measure window, after a roll, PSS is about 7 MiB higher again (206).
The animation and glyph caches are the likely reason. That's a guess, not measured.

## Phase 4a (2026-12-06)

Phase 4a adds the notification server, toasts, and the calendar popup with the notification
history. Toasts, popups and click catchers are windows only while they show, so an idle
shell has no new window. Measured in one session, the last Phase 3 commit against Phase 4a
(`dff7b4e`, before the review fixes):

| Metric | Phase 3 (`a3bd2b6`) | Phase 4a (`dff7b4e`) |
|---|---|---|
| Start-up (median of 10) | 186 ms (min 173, max 189) | 195 ms (min 184, max 231) |
| Idle CPU over 60 s | 0.083 % (50 ms of CPU time) | 0.067 % (40 ms of CPU time) |
| Wake-ups | 19.18 /s | 26.12 /s |
| Threads | 13 | 13 |
| VmRSS | 329 MiB | 348 MiB |
| Pss | 202 MiB | **212 MiB** |

**Idle work is still only the minute's roll.** Sampled every second over 70 s on Phase 4a:
zero context switches between minutes, and about 1,790 in the second after the minute
changes. The Phase 3 commit measured 19.18 /s here against 15.13 /s for nearly the same code
in the Phase 3 session, so the wake-up difference is within the spread between sessions
(a guess: it wasn't repeated enough to tell).

**Memory:** +10 MiB PSS, from the notification server and the new code loaded at start
(the notification, popup and calendar types). Not broken down further.

**While a popup or toast shows**, its window costs a render thread and GL context
(B-014) until it closes and unloads. Not measured.

## Phase 4b (2026-12-07)

Phase 4b adds quick settings, the volume pill and the night light, and with them
connections to PipeWire, NetworkManager, BlueZ, UPower and power-profiles-daemon, plus
`ddcutil detect` and a `busctl` check at start. Quick settings and the pill are windows only
while they show. Measured in one session, the last Phase 4a commit against Phase 4b:

| Metric | Phase 4a (`0d4ab39`) | Phase 4b (`013c929`) |
|---|---|---|
| Start-up (median of 10) | 172 ms (min 167, max 185) | **201 ms** (min 193, max 214) |
| Idle CPU over 60 s | 0.100 % (60 ms of CPU time) | 0.100 % (60 ms of CPU time) |
| Wake-ups | 23.68 /s | **30.08 /s** |
| Threads | 13 | 13 |
| VmRSS | 349 MiB | 341 MiB |
| Pss | 213 MiB | 211 MiB |

**Start-up: +29 ms**, from creating the system services' connections with the bar (the
volume, brightness and network icons need them). Not broken down further. A candidate if it
matters: create Brightness and Power only when quick settings first opens (their bar icon
aside).

**Wake-ups: about 4 /s between minutes, where 4a had none.** Sampled every second over 70 s:
a steady 4 context switches a second, 2 of them on the D-Bus thread, plus the minute's roll.
A probe that touches one service at a time puts all of the D-Bus ones on NetworkManager.
`gdbus monitor` shows why: NetworkManager broadcasts the wired device's traffic counters
(`Device.Statistics`) every 500 ms, and Quickshell's backend receives every property change
on its devices. Quickshell never sets that rate (no `RefreshRateMs` in its binary). It was
500 ms with no Kiri running, so another client set it: almost certainly Plasma's network
monitor in the session the tests run inside (a guess: Plasma wasn't stopped to confirm). In
the real Kiri session, without Plasma, the rate should be NetworkManager's default (off).
To check there: `busctl --system get-property org.freedesktop.NetworkManager
/org/freedesktop/NetworkManager/Devices/2 org.freedesktop.NetworkManager.Device.Statistics
RefreshRateMs`. CPU is unchanged.

**Memory:** flat (the 2 MiB less is within the spread between runs).

**After the review fixes** (`ca7bdbd`, same session): start-up 205 ms (min 195, max 211),
idle CPU 0.100 %, 28.97 wake-ups/s, 13 threads, VmRSS 337 MiB, Pss 209 MiB. Unchanged
within the spread.

## Phase 4c (2026-12-07)

Phase 4c adds the traffic figures (a 1 s timer while a bar shows), the update check (a
minute after start, then every 2 hours, through the fake in measurements), the clipboard
watcher (`wl-paste --watch`, a separate process, not counted below) and the clipboard
popup (a window only while open). Measured in one session, the last 4b commit against 4c:

| Metric | Phase 4b (`2d422d5`) | Phase 4c (`97c0486`) |
|---|---|---|
| Start-up (median of 10) | 179 ms (min 177, max 187) | 188 ms (min 186, max 193) |
| Idle CPU over 60 s | 0.067 % (40 ms of CPU time) | **0.300 %** (180 ms of CPU time) |
| Wake-ups | 23.20 /s | **44.78 /s** |
| Threads | 13 | 14 |
| VmRSS | 335 MiB | 343 MiB |
| Pss | 199 MiB | 204 MiB |

**Idle CPU and wake-ups: the live traffic figures.** They change every second, so the bar
redraws its text once a second on each output: about 2.3 ms of CPU a second, and about ten
context switches per redraw (the render thread, Wayland frame callbacks). A per-thread sample
over 20 s put it on the two render threads and the main thread. The headless test outputs
draw in software, so on the real GPU it should cost less (a guess, not measured there). It
stops while every screen shows a fullscreen window, so a game doesn't pay for it. That's the
price of showing live figures, which the design asks for; nothing else wakes between minutes.

**A first 4c run read 6.750 %.** That run's log shows the host's Bluetooth earbuds dropping
off (the sound output became "Dummy Output") and a monitor no longer answering DDC, in the
middle of the window. A second run, with no such events, gave the figures above. That the
events caused the spike is a guess; it wasn't reproduced on purpose.

**Memory:** +5 MiB PSS, the new services and the clipboard popup's code. Not broken down.

## Phase 4d (2026-12-07)

Phase 4d adds the tray: Quickshell's SystemTray, which also becomes the session's tray watcher
on D-Bus, and the hidden-icons popup and its menus (windows only while open). Measured in one
session, the end of 4c against 4d:

| Metric | Phase 4c (`0ed6f40`) | Phase 4d (`57bfe5b`) |
|---|---|---|
| Start-up (median of 10) | 186 ms (min 184, max 219) | 197 ms (min 194, max 199) |
| Idle CPU over 60 s | 0.300 % (180 ms of CPU time) | 0.317 % (190 ms of CPU time) |
| Wake-ups | 54.07 /s | 46.60 /s |
| Threads | 14 | 14 |
| VmRSS | 341 MiB | 341 MiB |
| Pss | 209 MiB | 209 MiB |

**Start-up +11 ms:** the bar now creates the tray service at start, which registers the tray
watcher on D-Bus. That's a guess from what changed; it wasn't profiled. **Idle:** unchanged
within the noise (the traffic figures still dominate, as in 4c); the tray has no timers.
**Memory:** unchanged.

The 4c figures here differ from the 4c section above (start-up 188 vs 186 ms, wake-ups 44.78
vs 54.07 /s): same commit family, a different run. Run-to-run spread is about that size.

## Phase 4e (2026-12-07)

Phase 4e adds the reduced-motion setting (a binding into the tokens) and the screen-share
picker: the `ScreenShare` service with its IPC handler, and the cards (windows only while a
request is open). The dock menu's keys needed no shell change. Measured in one session, the
end of 4d against 4e:

| Metric | Phase 4d (`6a61059`) | Phase 4e (`a85f515`) |
|---|---|---|
| Start-up (median of 10) | 163 ms (min 161, max 166) | 169 ms (min 169, max 171) |
| Idle CPU over 60 s | 0.250 % (150 ms of CPU time) | 0.233 % (140 ms of CPU time) |
| Wake-ups | 45.58 /s | 48.57 /s |
| Threads | 14 | 14 |
| VmRSS | 340 MiB | 340 MiB |
| Pss | 207 MiB | 206 MiB |

**Start-up +6 ms:** the share picker's loader reads `ScreenShare.loaded` at start, which
creates the service and registers its IPC handler. That's a guess from what changed; it
wasn't profiled. **Idle and memory:** unchanged within the noise; nothing new runs while no
share request is open.

**The real session** (first login, `docs/recovery.md`): 289 MiB in `kiri-shell.service`
two minutes in, and 0.39 % CPU over 30 s while the owner typed in a terminal, in line with
the figures above.

These 4d figures are lower than the 4d section's (163 vs 197 ms): a different session, after
a reboot. Compare figures only within one table.

**After the review fixes** (`6cb83a0`: the share folder sweep at start, among others), three
runs: start-up 169, 169 and 171 ms; idle CPU 0.200, 0.250 and 0.250 %; PSS 222, 207 and
209 MiB. The 222 MiB run is out of line with the other two and with every earlier run, and
wasn't reproduced; its cause wasn't found. Read as unchanged from `a85f515`.

## Phase 5 (2026-12-07)

Phase 5 adds the launcher: the `Launcher` service (built only when it opens), its popup
(loaded only while open or closing), the recently used apps in the state file, and the
search model. Measured in one session, the `phase-4e` tag against Phase 5:

| Metric | Phase 4e (`2ec2b30`) | Phase 5 (`79acbaf`) | Phase 5 after the review fixes (`0750ead`) |
|---|---|---|---|
| Start-up (median of 10) | 179 ms (min 177, max 187) | 192 ms (min 185, max 202) | 190 ms (min 184, max 228) |
| Idle CPU over 60 s | 0.267 % (160 ms) | 0.300 % (180 ms) | 0.250 % (150 ms) |
| Wake-ups | 42.00 /s | 54.32 /s | 42.90 /s |
| Threads | 14 | 14 | 14 |
| VmRSS | 331 MiB | 333 MiB | 335 MiB |
| Pss | 193 MiB | 195 MiB | 197 MiB |

**Start-up +11 ms:** the guess is QML compiling the launcher's files, which `shell.qml`
names in its loader even though nothing is created until the launcher opens. Not profiled.
**Idle:** unchanged; the 54 wake-ups of the first Phase 5 run didn't repeat. Nothing runs
while the launcher is closed. **Memory:** +2 to 4 MiB, within the run-to-run spread.

**Opening and closing** (headless, 1920×1080, one output; a script toggling it five times):
the first frame shows 96 to 135 ms after `qs ipc call launcher toggle` starts, which
includes starting the `qs` client. PSS was 151 MiB before the first open, about 209 MiB
while open, and about 190 MiB after each close, flat over five cycles (no growth). Unloading
on close frees about 19 MiB; what stays after the first open (about 39 MiB) wasn't broken
down (likely icon and glyph caches and the driver's per-window allocations; a guess).
Keeping the closed launcher loaded would hold those 19 MiB to save part of the 100 ms, so
it unloads like the other popups.

## Phase 6 (2026-12-07)

Phase 6 adds the lock screen (the `Lock` service with its PAM context, and a session lock
that holds no surfaces until it locks), idle (three idle monitors and an MPRIS watch), the dim
veil (loaded only while dimmed), and the `locked` flag in the state file. Measured in one
session, the `phase-5` tag against Phase 6 before the review:

| Metric | Phase 5 (`17dfcb3`) | Phase 6 (`a8f69dd`) |
|---|---|---|
| Start-up (median of 10) | 178 ms (min 177, max 182) | 191 ms (min 190, max 192) |
| Idle CPU over 60 s | 0.233 % (140 ms) | 0.250 % (150 ms) |
| Wake-ups | 43.95 /s | 51.18 /s |
| VmRSS | 332 MiB | 331 MiB |
| Pss | 194 MiB | 193 MiB |

**Start-up +13 ms**, broken down with variants in a throwaway worktree (20 s idle windows):
without the idle service 187 ms (idle costs about 4 ms: the MPRIS service and three idle
notifications), without the lock screen 186 ms (about 5 ms: the PAM module and the session
lock). Both have to exist from the start: the lock to lock again after a crash, idle to
start counting. Kept. **Idle:** CPU unchanged; labwc does the idle timing, and the shell
runs no timer for it. Wake-ups vary between runs here (44 to 94 /s in the short variant
runs), so the +7 /s isn't read as a change. **Memory:** unchanged. Phase 5's own start-up
measured 178 ms today against 190 ms in its own session: compare within a session only.

## Phase 7 (2026-12-07)

Phase 7 is app theming: nearly all of it lives outside the shell (generated theme files and
install-time settings). The shell itself only gained two tokens and new config defaults (the
terminal is Ghostty). The machine was busy during the measurement (load average 12 to 19,
with the owner's Kiri session running), so both commits were measured back to back in one
session; the absolute numbers aren't comparable with Phase 6's quieter run.

| Metric | Phase 6 (`25cee31`, tag `phase-6`) | Phase 7 (`587c646`) |
|---|---|---|
| Start-up (median of 10) | 380 ms (min 371, max 394) | 396 ms (min 370, max 441) |
| Idle CPU over 60 s | 0.450 % (270 ms) | 0.450 % (270 ms) |
| Pss | 226 MiB | 217 MiB |

**No change read into these:** the start-up ranges overlap (the +16 ms median sits inside
Phase 7's 71 ms spread under load), idle CPU is identical, and Pss moves with load. Nothing
in the shell's start-up path changed. Re-measure on a quiet machine next phase.

## Phase 8 (2026-12-07): the performance pass

Phase 8's runtime changes are small: a `Screens` service that leaves Qt's placeholder screen
out, an empty config read without a warning, and a log rule in the unit (not used by
measurements). `scripts/measure` gained a **start-up CPU** metric (`utime + stime` of `qs`
when the shell is ready) and `--src DIR`, which measures an older tree's `src/` with
today's method.

**The machine was busy throughout** (load average 10 to 19 on 12 hardware threads: the
owner's builds, a VM and a browser). Start-up is CPU-bound (its CPU time is about its wall
time), so contention inflates it, CPU time included. All runs below were back to back in
one session, so they compare with each other, not with earlier phases' quieter numbers.

| Metric | Phase 0 (`f0f1d08`, its own script) | Phase 7 (`95840a0`) | Phase 8 (`41e889d`) |
|---|---|---|---|
| Start-up (median of 10) | 147 ms | 388 ms (load 16) | 300 ms (load 10 to 14) |
| Start-up CPU (median of 10) | not measured (\*) | 405 ms | 320 ms |
| Idle CPU over 60 s | 0.000 % | 0.433 % | 0.417 % |
| Wake-ups | 0.00 /s | 59.58 /s | 57.17 /s |
| Pss | 122 MiB | 220 MiB | 231 MiB |

(\*) Phase 0's shell doesn't log the per-output bar lines today's readiness check waits for.

**Phase 8 against Phase 7: no change read.** Idle CPU and wake-ups match; start-up moved
with the load (the Phase 8 run had the quieter minute); Pss moved by 11 MiB between two runs
of near-identical code, as it has moved under load before (Phase 7: 226 against 217).

**Against the Phase 0 baseline, every change is explained** by an earlier phase, measured
when it was added:

| Change since Phase 0 | Where it comes from |
|---|---|
| Start-up +about 80 ms on a quiet machine (113 → 191 ms at Phase 6) | Each phase's surfaces and services: the dock (Phase 2), the desktop and its fonts (3), the status services (4). Nothing starts that isn't on screen; popups and the launcher load on demand. |
| Idle CPU 0 → about 0.25 % on a quiet machine, 0.4 % under load | The live network figures redraw the bar once a second (Phase 4c, the design's), and the clock's digits roll once a minute (Phase 3). Both stop under a fullscreen window. Nothing else wakes. |
| Pss +about 85 to 100 MiB | Mostly per-window render state: Qt's threaded render loop gives each bar, dock and desktop window its own render thread and GL context (B-014: about 27 MiB for 4 windows at Phase 2, plus about 25 MiB for the 2 desktop windows at Phase 3). The rest is the services' code and the fonts. |

**What would change it:** Qt's basic render loop (`QSG_RENDER_LOOP=basic`) measured 27 MiB
less at Phase 2 (B-014), and also avoids the lock screen crash on unplugging a monitor
(B-039). It renders every window from the main thread, so its smoothness on the real
monitors has to be checked first. That's the owner's decision.

**Still to do:** re-measure all three on an idle machine (nothing else running for the
ten minutes `scripts/measure` takes three times), with `--src` for each tree.

## Phase 9 (2026-12-08): the owner's requests

Measured with `scripts/measure`, Phase 8's `src/` (`2ef95ca`, through `--src`) and Phase 9's
back to back, twice, in opposite order. The first pair ran while other work started on the
machine (load average 5 to 17), the second on a quieter one (2 to 5).

| Metric | Phase 8, busy | Phase 9, busy (`d3c99d8`) | Phase 9, quiet (`29c276c`) | Phase 8, quiet |
|---|---|---|---|---|
| Start-up (median of 10) | 206 ms | 422 ms | 200 ms | 300 ms |
| Start-up CPU (median of 10) | 235 ms | 415 ms | 235 ms | 325 ms |
| Idle CPU over 60 s | 0.417 % | 0.283 % | 0.150 % | 0.367 % |
| Wake-ups | 43.63 /s | 32.10 /s | 23.17 /s | 42.03 /s |
| Threads | 14 | 12 | 12 | 14 |
| Pss | 197 MiB | 158 MiB | 160 MiB | 201 MiB |

**Start-up: no change read.** The two pairs point opposite ways by about 100 to 200 ms, each
time the later run being the slower one, which is the load, not the code.

**Idle CPU, wake-ups, threads and memory went down**, the same in both pairs: about 40 MiB
less Pss, two fewer threads, a quarter to a half fewer wake-ups. The second screen has no
bar or dock any more (main screen only), so two windows, their render threads and GL
contexts are gone (B-014's per-window cost), and the per-second network figures redraw one
bar instead of two. The other screen's desktop window stays, without its clock and sun.

Not measured by `scripts/measure`, and reasoning only: the icon skin's shader runs when an
icon is drawn, not while idle (ADR 0009); the dock starts empty, so it draws fewer icons at
start than Phase 8's 11 pins; Dusk changes no work while idle.

## Phase 10 (2026-12-08): app logos in Kiri's style

Measured with `scripts/measure`, Phase 9's `src/` (tag `phase-9`, through `--src`) and Phase
10's (`5d7b0e2`), in three pairs, the second in the opposite order. The machine settled
during the runs (load average 2.5 at the start, 0.8 by the third pair).

| Metric | Phase 9, 1 | Phase 10, 1 | Phase 10, 2 | Phase 9, 2 | Phase 9, 3 | Phase 10, 3 |
|---|---|---|---|---|---|---|
| Start-up (median of 10) | 235 ms | 238 ms | 235 ms | 196 ms | 194 ms | 197 ms |
| Start-up CPU (median of 10) | 250 ms | 260 ms | 250 ms | 220 ms | 220 ms | 220 ms |
| Idle CPU over 60 s | 0.233 % | 0.183 % | 0.200 % | 0.133 % | 0.133 % | 0.150 % |
| Wake-ups | 25.90 /s | 26.10 /s | 29.95 /s | 25.90 /s | 25.35 /s | 24.28 /s |
| Threads | 12 | 12 | 12 | 12 | 12 | 12 |
| Pss | 184 MiB | 178 MiB | 184 MiB | 184 MiB | 186 MiB | 184 MiB |

**No change read.** The 40 ms between the second pair's runs follows the load (the third
pair, on a quiet machine, is 3 ms apart), and every other figure moves both ways between
pairs. The measured session starts with an empty dock and a closed launcher, so it asks
for no icons; the shader it no longer has ran only when an icon was drawn.

Converting, measured outside the shell: `scripts/icon-sheet` converts all 62 of the
owner's apps from nothing in 10.7 s (10.0 s CPU, one core), and that includes drawing each
app's original and the sheet itself, so it's an upper bound. The shell does the same once,
in the background, in runs of 24, the first time the launcher opens; after that each
icon is read from the cache. The cache for those 62 apps is 744 KiB (two 96 px PNGs and a
note per icon). At start, the icons already in the cache take one run of `kiri-icons`
(B-048). Nothing runs while idle.

## Phase 10b (2026-12-08): the owner's follow-ups

Measured with `scripts/measure`, Phase 10's `src/` (tag `phase-10`, through `--src`) and
Phase 10b's, alternating, on a quiet machine (load average 0.3 to 1.6).

| Metric | Phase 10, 1 | Phase 10b, 1 | Phase 10, 2 | Phase 10b, 2 |
|---|---|---|---|---|
| Start-up (median of 10) | 191 ms | 194 ms | 189 ms | 196 ms |
| Start-up CPU (median of 10) | 240 ms | 250 ms | 200 ms | 245 ms |
| Idle CPU over 60 s | 0.150 % | 0.150 % | 0.117 % | 0.133 % |
| Wake-ups | 24.70 /s | 25.25 /s | 24.52 /s | 22.65 /s |
| Threads | 12 | 12 | 12 | 12 |
| Pss | 158 MiB | 163 MiB | 159 MiB | 158 MiB |

**Start-up: about 5 ms slower, perhaps.** Both Phase 10b runs are a few milliseconds behind
both Phase 10 runs; the new display layout service starts with the shell. Within the
spread of earlier phases, so a guess, not a measured cost. **Idle: no change**: the display
layout service runs nothing while the screens stay as they are, and its start-up guard is
one 15 s timer. **Memory: no change** (the second Phase 10b run matches Phase 10).

Not measured by `scripts/measure`, whose dock is empty: converted icons now load at 96 px
instead of the size they're drawn at (40 or 48), with mipmaps, about 50 KiB of texture an
icon instead of about 8; tens of icons, so under a few MiB.

## Phase 11a (2026-12-08): the owner's upgrades

Measured with `scripts/measure`, Phase 10b's `src/` (tag `phase-10b`, through `--src`) and
Phase 11a's, alternating, on a quiet machine (load average 1.3 to 2.0).

| Metric | Phase 10b, 1 | Phase 11a, 1 | Phase 10b, 2 | Phase 11a, 2 |
|---|---|---|---|---|
| Start-up (median of 10) | 212 ms | 215 ms | 206 ms | 218 ms |
| Start-up CPU (median of 10) | 250 ms | 280 ms | 240 ms | 285 ms |
| Idle CPU over 60 s | 0.133 % | 0.217 % | 0.167 % | 0.233 % |
| Wake-ups | 27.95 /s | 40.83 /s | 27.83 /s | 43.72 /s |
| Threads | 12 | 13 | 12 | 13 |
| Pss | 168 MiB | 174 MiB | 173 MiB | 177 MiB |

**Idle: about 0.08 % more CPU and 14 more wake-ups a second, measured, and expected.** The
bar's system metrics have no event source, so they read `/proc/stat` and `/proc/meminfo`
every 2 s and `df` every minute while the bar shows; the GPU reading arrives from
`nvidia-smi` every 2 s on this machine. The extra thread is the `Process` reader for
`nvidia-smi`. All of it stops under a fullscreen window (`scripts/test-ui` checks that the
readings stop), and `bar.metrics: []` turns it off. `nvidia-smi`'s own CPU isn't in these
numbers (another process); measured separately earlier in the phase, it rounds to 0 %.
**Start-up: about 7 ms and 35 ms of CPU more**, from the stats service, the tray watcher
now started with the shell, and the desktop's menu. **Memory: about 5 MiB more** (both runs),
within the spread of earlier phases but consistent here.

## Phase 11b (2026-12-09): the Kiri Settings window

Measured with `scripts/measure`, Phase 11a's `src/` (tag `phase-11a`, through `--src`) and
Phase 11b's, alternating, on a quiet machine (load average about 1.0).

| Metric | Phase 11a, 1 | Phase 11b, 1 | Phase 11a, 2 | Phase 11b, 2 |
|---|---|---|---|---|
| Start-up (median of 10) | 193 ms | 204 ms | 190 ms | 203 ms |
| Start-up CPU (median of 10) | 300 ms | 300 ms | 195 ms | 295 ms |
| Idle CPU over 60 s | 0.150 % | 0.133 % | 0.133 % | 0.150 % |
| Wake-ups | 34.25 /s | 33.52 /s | 30.00 /s | 33.28 /s |
| Threads | 13 | 13 | 13 | 13 |
| Pss | 167 MiB | 163 MiB | 160 MiB | 160 MiB |

**Start-up: about 12 ms more, in every run.** shell.qml now imports the `settings` module
and starts the `Settings` singleton (its page list and IPC target); the window itself is a
`LazyLoader` and isn't made until it opens. Start-up CPU is the same, apart from one Phase
11a run whose CPU times were unusually low (190–200 ms in most of its runs, against 270–300
ms in all others). **Idle and memory: no change**, within the runs' spread: the Settings
window does nothing while closed, and Config's write path runs only when a setting changes.
