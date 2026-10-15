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
date +%s.%N >"$run_dir/qs.start"
qs --no-color --log-times -p "$src_dir" >"$run_dir/qs.log" 2>&1 &
pid=$!
printf '%s\n' "$pid" >"$run_dir/qs.pid"

status=0
wait "$pid" || status=$?
printf '%s\n' "$status" >"$run_dir/qs.exit"
