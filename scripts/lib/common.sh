# shellcheck shell=bash
# common.sh: helpers shared by the scripts in scripts/. It finds tools, prints messages, and
# provides the safety checks that keep the nested dev session from touching the owner's real
# session. Source it; don't run it.

# Absolute path of the repository root.
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly REPO_ROOT
# Where local runs keep logs and measurements (git-ignored). It's used by the scripts that
# source this file, which shellcheck can't see when it checks this file on its own.
# shellcheck disable=SC2034
readonly DEV_DIR="$REPO_ROOT/.dev"
# The Quickshell version this repo is pinned to (docs/dependencies.md, ADR 0002).
readonly PINNED_QUICKSHELL="0.3.2"
# Where nested and headless runs keep the labwc config and theme generated from the tokens
# (scripts/gen-labwc): pass config/labwc to labwc -C, and use data as XDG_DATA_HOME, the only
# variable place labwc searches for themes.
readonly LABWC_GEN_DIR="$DEV_DIR/labwc"

# Prints an informational message to stderr.
info() { printf '%s: %s\n' "${0##*/}" "$*" >&2; }

# Prints a warning to stderr.
warn() { printf '%s: warning: %s\n' "${0##*/}" "$*" >&2; }

# Prints an error to stderr and exits with status 1.
die() {
	printf '%s: error: %s\n' "${0##*/}" "$*" >&2
	exit 1
}

# Exits with an error unless every named command is on PATH.
require_cmd() {
	local cmd
	for cmd in "$@"; do
		command -v "$cmd" >/dev/null 2>&1 || die "'$cmd' not found; see docs/discovery.md section 5 for the package list"
	done
}

# Prints the path of a Qt tool (qmllint, qmlformat, qmltestrunner). Arch keeps these in
# /usr/lib/qt6/bin, which isn't on PATH.
qt_tool() {
	local name="$1" candidate
	for candidate in "/usr/lib/qt6/bin/$name" "$(command -v "$name" 2>/dev/null)" "$(command -v "${name}6" 2>/dev/null)"; do
		if [[ -n "$candidate" && -x "$candidate" ]]; then
			printf '%s\n' "$candidate"
			return 0
		fi
	done
	die "Qt tool '$name' not found (expected in /usr/lib/qt6/bin, package qt6-declarative)"
}

# Warns when the installed Quickshell isn't the pinned version, because the QML API changes
# between releases.
check_quickshell_version() {
	local version
	version="$(qs --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1 || true)"
	if [[ "$version" != "$PINNED_QUICKSHELL" ]]; then
		warn "Quickshell ${version:-unknown} installed, repo is pinned to $PINNED_QUICKSHELL (ADR 0002)"
	fi
}

# Exits unless we're inside a running Wayland session. The dev scripts only ever run labwc
# nested, as a window, never on the real display hardware.
require_nested_host() {
	[[ -n "${WAYLAND_DISPLAY:-}" ]] || die "no WAYLAND_DISPLAY: this script only runs labwc nested inside a running Wayland session"
}

# Environment for any labwc that must not affect the host session:
# - LABWC_UPDATE_ACTIVATION_ENV=0: no pushing of its variables into the host's
#   systemd/D-Bus activation environment (labwc skips it without a DRM backend anyway; this is
#   a second safeguard, see labwc(1));
# - QT_NO_XDG_DESKTOP_PORTAL=1: no XDG desktop portal use by Qt. On the private dev D-Bus bus,
#   Qt's portal registration activates fresh portal backends (kde, gtk, kwallet) that talk to
#   the host compositor, and it fails with "Connection already associated with an
#   application ID". The nested shell doesn't need portals before Phase 1.
# - KIRI_DEV=1: marks a development session. The shell never takes it for the installed
#   session, so Log out never runs `uwsm stop` and Power off is never offered (Session.qml).
# - KIRI_RUNTIME_DIR: where the screen-share picker's pipes go (services/ShareModel.js), so a
#   development shell never answers, or clears away, a request in the real session's
#   $XDG_RUNTIME_DIR/kiri-shell. Headless runs set their own, inside their run directory.
# - KIRI_ICONS and KIRI_ICON_CACHE: the repo's icon converter, and a cache of converted icons
#   under .dev/ that every development and test run shares (services/AppIcons.qml), so
#   runs never read or fill ~/.cache/kiri-shell, and convert each app's icon once.
# The backend is set separately by each caller (wayland for scripts/dev, headless for runs);
# never the DRM backend.
readonly NESTED_ENV=(LABWC_UPDATE_ACTIVATION_ENV=0 QT_NO_XDG_DESKTOP_PORTAL=1 KIRI_DEV=1 KIRI_RUNTIME_DIR="$DEV_DIR/runtime"
	KIRI_ICONS="$REPO_ROOT/scripts/kiri-icons" KIRI_ICON_CACHE="$DEV_DIR/icon-cache"
	KIRI_DISPLAYS="$REPO_ROOT/scripts/lib/fake-displays")
# Variables removed for any nested labwc: the installed session's markers and commands
# (scripts/install). A terminal in the installed session has them, and a nested session
# started from it would otherwise inherit them and pass for the real one, or, through
# KIRI_APPEARANCE, switch the real apps' theme when its Dusk switch changes. NESTED_ENV
# replaces KIRI_DISPLAYS with a fake that saves nothing.
readonly NESTED_UNSET=(KIRI_SESSION KIRI_APP_LAUNCHER KIRI_APPEARANCE KIRI_DISPLAYS)

# Exports NESTED_ENV and the wayland backend, so labwc runs as a window in the host session
# and can never take over the real display.
export_nested_labwc_env() {
	unset "${NESTED_UNSET[@]}"
	export WLR_BACKENDS=wayland
	export "${NESTED_ENV[@]}"
}

# Regenerates the labwc config and theme in LABWC_GEN_DIR from the current tokens.
generate_labwc() {
	"$REPO_ROOT/scripts/gen-labwc" "$LABWC_GEN_DIR" 2>/dev/null ||
		die "generating the labwc config failed; run scripts/gen-labwc $LABWC_GEN_DIR to see why"
}

# Makes sure src/.qmlls.ini exists. Quickshell only generates its editor tooling (a
# `qs.*` module tree for qmlls) when this file is present, and it then replaces the file with
# a symlink into its runtime directory. The file is git-ignored because the link is
# machine-specific.
ensure_tooling_ini() {
	[[ -e "$REPO_ROOT/src/.qmlls.ini" || -L "$REPO_ROOT/src/.qmlls.ini" ]] || : >"$REPO_ROOT/src/.qmlls.ini"
}

# Starts the shell in a headless labwc (no window, no real display) with $1 virtual outputs,
# on a private D-Bus bus. The run's files go in the run directory $2, which must be inside
# .dev/ and is emptied first: qs.log, qs.pid, qs.start, qs.exit, wayland-display and
# labwc.log. The shell reads a config path that doesn't exist, so runs don't depend on the
# user's config, and keeps its state file in the run directory, never the user's. Its update
# check runs scripts/lib/fake-checkupdates, which answers from $run_dir/updates.txt; its
# clipboard history is $run_dir/cliphist.db; the share picker's pipes go in $run_dir/runtime,
# never the real session's folder. Sets LABWC_RUN_PID to the background pid, which is also
# the id of the session's own process group. Installs traps so that an early exit (die, Ctrl+C) still
# tears the session down. The shell comes from src/, or from SESSION_SRC if set (scripts/measure
# --src, to measure an older tree with today's method). SESSION_ICONS, if set, replaces the
# icon converter (scripts/test-failures names one that doesn't exist).
start_headless_session() {
	local outputs="$1" run_dir="$2" src="${SESSION_SRC:-$REPO_ROOT/src}"
	[[ "$run_dir" == "$DEV_DIR"/?* ]] || die "run directory must be inside $DEV_DIR: '$run_dir'"
	rm -rf "${run_dir:?}"
	mkdir -p "$run_dir"
	# setsid gives the session its own process group, so teardown reaches dbus-run-session,
	# labwc and qs together. A background job here isn't a group leader, so setsid doesn't
	# fork and $! stays the group id.
	local unset_args=() icon_args=() name
	for name in "${NESTED_UNSET[@]}"; do
		unset_args+=(-u "$name")
	done
	[[ -z "${SESSION_ICONS:-}" ]] || icon_args=(KIRI_ICONS="$SESSION_ICONS")
	setsid env "${unset_args[@]}" "${NESTED_ENV[@]}" "${icon_args[@]}" WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS="$outputs" \
		KIRI_CONFIG_FILE="$run_dir/no-config.json" KIRI_STATE_FILE="$run_dir/state.json" \
		KIRI_CHECKUPDATES="$REPO_ROOT/scripts/lib/fake-checkupdates" KIRI_FAKE_UPDATES="$run_dir/updates.txt" \
		KIRI_APPEARANCE="$REPO_ROOT/scripts/lib/fake-appearance" \
		KIRI_CLIPHIST_DB="$run_dir/cliphist.db" KIRI_RUNTIME_DIR="$run_dir/runtime" \
		XDG_DATA_HOME="$LABWC_GEN_DIR/data" \
		QS_CONFIG_PATH="$src" \
		dbus-run-session -- labwc -C "$LABWC_GEN_DIR/config/labwc" \
		-S "$(printf '%q %q %q' "$REPO_ROOT/scripts/lib/session.sh" "$run_dir" "$src")" \
		>"$run_dir/labwc.log" 2>&1 &
	LABWC_RUN_PID=$!
	trap kill_headless_session EXIT
	trap 'exit 130' INT
	trap 'exit 143' TERM
}

# Prints token $1 of src/theme/Tokens.qml as written there (a colour as "#RRGGBB"). A colour
# with a value per theme (inkKiri, inkDusk) gives theme $2's: Kiri, the default, or Dusk.
token() {
	local theme="${2:-Kiri}" name value
	for name in "$1$theme" "$1"; do
		value="$(sed -nE "s/^[[:space:]]*readonly property [a-z]+ $name: \"?([^\"]*)\"?$/\1/p" "$REPO_ROOT/src/theme/Tokens.qml")"
		[[ -n "$value" ]] && break
	done
	printf '%s\n' "$value"
}

# Kills whatever is left of the headless session's process group. Used on early exits and
# when a clean stop times out.
kill_headless_session() {
	if [[ -n "${LABWC_RUN_PID:-}" ]]; then
		kill -KILL -- "-$LABWC_RUN_PID" 2>/dev/null || true
		wait "$LABWC_RUN_PID" 2>/dev/null || true
		LABWC_RUN_PID=""
	fi
}

# Waits up to $3 seconds until the shell in run directory $1 has logged "started", a bar
# (on the main screen) and one "desktop created" line per output ($2). Returns 1 on timeout
# or if the session died.
wait_for_shell_ready() {
	local run_dir="$1" outputs="$2" timeout_s="$3" waited=0 desktops
	while ((waited < timeout_s * 10)); do
		if [[ -f "$run_dir/qs.log" ]] && grep -q 'kiri.shell: started' "$run_dir/qs.log" &&
			grep -q 'kiri.bar: bar created on' "$run_dir/qs.log"; then
			desktops="$(grep -c 'kiri.desktop: desktop created on' "$run_dir/qs.log" || true)"
			((desktops >= outputs)) && return 0
		fi
		kill -0 "$LABWC_RUN_PID" 2>/dev/null || return 1
		sleep 0.1
		waited=$((waited + 1))
	done
	return 1
}

# Stops the shell in run directory $1 with SIGTERM and waits up to 10 s for labwc to follow.
# Sets LABWC_RUN_STATUS to labwc's exit status. Kills it and returns 1 if it hangs.
# Call it directly, not in $(...): only this shell can wait for the session it started.
# LABWC_RUN_STATUS is read by the caller, which shellcheck can't see from this file.
# shellcheck disable=SC2034
stop_headless_session() {
	local run_dir="$1" waited=0
	LABWC_RUN_STATUS=0
	if [[ -f "$run_dir/qs.pid" ]]; then
		kill -TERM "$(<"$run_dir/qs.pid")" 2>/dev/null || true
	fi
	while kill -0 "$LABWC_RUN_PID" 2>/dev/null; do
		if ((waited >= 100)); then
			kill_headless_session
			return 1
		fi
		sleep 0.1
		waited=$((waited + 1))
	done
	wait "$LABWC_RUN_PID" || LABWC_RUN_STATUS=$?
	# Catches anything that outlived dbus-run-session.
	kill -KILL -- "-$LABWC_RUN_PID" 2>/dev/null || true
	LABWC_RUN_PID=""
}

# Prints every WARN/ERROR/FATAL line of shell log $1, except fixed strings listed in
# scripts/lib/known-warnings. Colour codes are stripped first. Plain substring matching in
# bash: grep with an empty pattern list misbehaves, and the list is meant to become empty.
shell_log_problems() {
	local log="$1" line pattern tolerated
	local -a known flagged
	mapfile -t known < <(grep -vE '^\s*(#|$)' "$REPO_ROOT/scripts/lib/known-warnings" || true)
	# A machine with no sound output connected: the shell says so, as it should.
	host_has_sound_output || known+=("kiri.services.audio: no sound output")
	mapfile -t flagged < <(
		sed 's/\x1b\[[0-9;]*m//g' "$log" | grep -E '(^|[[:space:]])(WARN|ERROR|FATAL)([[:space:]]|:)' || true
	)
	for line in "${flagged[@]}"; do
		tolerated=false
		for pattern in "${known[@]}"; do
			if [[ "$line" == *"$pattern"* ]]; then
				tolerated=true
				break
			fi
		done
		$tolerated || printf '%s\n' "$line"
	done
}

# True if the machine's PipeWire has a default sound output. (wpctl get-volume succeeds with
# no output, printing nothing; inspect fails.)
host_has_sound_output() {
	command -v wpctl >/dev/null 2>&1 && wpctl inspect @DEFAULT_AUDIO_SINK@ >/dev/null 2>&1
}

# Prints the host's systemd user environment, sorted, so it can be compared later.
snapshot_user_env() {
	systemctl --user show-environment 2>/dev/null | sort
}

# Exits with an error if the host's systemd user environment differs from the snapshot in $1.
verify_user_env_unchanged() {
	local before="$1" after
	after="$(snapshot_user_env)"
	if [[ "$before" != "$after" ]]; then
		warn "the host's systemd user environment changed during the run:"
		diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") >&2 || true
		die "host session environment was modified; inspect with 'systemctl --user show-environment'"
	fi
	info "host systemd user environment unchanged"
}
