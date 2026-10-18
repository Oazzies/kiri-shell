# Performance

Budgets are set from measurements. Every phase re-measures with the same method and reports
the change in its handover.

## Method

Run `scripts/measure` (defaults: 10 start-up runs, a 60 s idle window, 2 outputs) on a clean
tree. It starts the shell from `src/` in a **headless** labwc: no window and no real display,
on a private D-Bus bus, with no user config. Every phase measures under the same conditions.

| Metric | How |
|---|---|
| Start-up | Time from just before `qs` is executed (`scripts/lib/session.sh`) to its `greige.shell: started` log line (`qs --log-times`, millisecond resolution). Median of 10 fresh runs. |
| Idle CPU | `utime + stime` of the `qs` process from `/proc/PID/stat`, over 60 s, starting 10 s after start-up. Resolution: 1 clock tick (10 ms), so "0" means under 10 ms per minute. |
| Wake-ups | Voluntary plus involuntary context switches per second, summed over **all threads** of `qs` (`/proc/PID/task/*/status`; the process-level file counts only the main thread), over the same window. Threads that start or exit during the window are skipped. This is a proxy for timers and polling. |
| Memory | `VmRSS` (`/proc/PID/status`) and `Pss` (`/proc/PID/smaps_rollup`) at the end of the idle window. PSS shares shared libraries fairly between processes, so it's the better number to compare. RSS counts the NVIDIA GL libraries in full. |

The shell runs as a single process (`qs`). The compositor's own cost isn't included. Raw
results are appended to `.dev/measure/results.txt`, which isn't committed.

**What headless doesn't capture:** real-display composition, and GPU time in labwc. Numbers
in a real session will differ; they'll be measured separately once a real session is allowed
(Phase 1).

## Phase 0 baseline (2026-12-06, commit 0b4c170)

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
  libraries, not Greige's code. Later phases report the change against 109 MiB PSS.
- Run-to-run noise seen so far: start-up ±5 ms on the median, PSS ±2 MiB. Idle CPU sometimes
  reads one clock tick (10 ms per 60 s), with no wake-ups. Repeat runs read 0, so this is the
  limit of the method's resolution.
- Re-measured after the Quickshell rebuild (2026-12-06): start-up 113 ms, PSS 109 MiB, idle
  0 %. No change.
