#!/usr/bin/env bash
# session.sh: the session command that scripts/smoke and scripts/measure give to labwc
# (`labwc -S`). It runs inside the compositor, records the compositor's socket and the launch
# time, starts the shell with its log in RUN_DIR, and waits for the shell to exit. labwc exits
# right after it, so shutdown always stops the shell before the compositor.
# Usage: session.sh RUN_DIR SRC_DIR
set -euo pipefail

run_dir="$1"
src_dir="$2"

printf '%s\n' "${WAYLAND_DISPLAY:?labwc did not set WAYLAND_DISPLAY}" >"$run_dir/wayland-display"
# labwc's own X server (Xwayland), for X11 test apps such as scripts/test-games' Wine game.
printf '%s\n' "${DISPLAY:-}" >"$run_dir/display"
date +%s.%N >"$run_dir/qs.start"
# Without the KDE platform theme, as systemd/kiri-shell.service starts the real shell: run from
# inside a Kiri session, the test shell would otherwise inherit it, read the user's own
# kdeglobals and warn that its icon theme isn't in the test session's data folder.
env -u QT_QPA_PLATFORMTHEME qs --no-color --log-times -p "$src_dir" >"$run_dir/qs.log" 2>&1 &
pid=$!
printf '%s\n' "$pid" >"$run_dir/qs.pid"

status=0
wait "$pid" || status=$?
printf '%s\n' "$status" >"$run_dir/qs.exit"
