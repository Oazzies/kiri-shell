#!/usr/bin/env bash
# test-install.sh: runs scripts/install and scripts/uninstall against a throwaway HOME and
# checks what they write, back up, restore and remove. scripts/check runs it. It never sees
# the real home: HOME points into a temporary directory, the XDG variables are unset, and
# --no-reload keeps it away from the systemd user manager.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp:?}"' EXIT
fake_home="$tmp/home"
mkdir -p "$fake_home"
failures=0

# Prints a failure and counts it.
fail() {
	printf 'test-install: FAIL: %s\n' "$*" >&2
	failures=$((failures + 1))
}

# Runs scripts/$1 with the fake HOME and the given arguments.
run() {
	local script="$1"
	shift
	env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u XDG_STATE_HOME -u XDG_CACHE_HOME HOME="$fake_home" \
		"$repo/scripts/$script" --no-reload "$@" >"$tmp/out.log" 2>&1
}

# Prints every file and directory under the fake HOME, with a checksum for files.
snapshot() {
	(cd "$fake_home" && find . -mindepth 1 | sort | while read -r p; do
		if [[ -f "$p" ]]; then printf '%s %s\n' "$p" "$(sha256sum <"$p" | cut -c1-16)"; else printf '%s/\n' "$p"; fi
	done)
}

[[ "$fake_home" == "$tmp"/* ]] || {
	echo "test-install: refusing to run: fake HOME isn't inside the temp dir" >&2
	exit 1
}

expected=(
	.config/labwc/rc.xml
	.config/labwc/autostart
	.config/labwc/shutdown
	.config/labwc/environment
	.config/xdg-desktop-portal/labwc-portals.conf
	.config/xdg-desktop-portal-wlr/labwc
	.config/systemd/user/greige-session.target
	.config/systemd/user/greige-shell.service
	.local/share/greige/shell/shell.qml
	.local/share/themes/Greige/labwc/themerc
	.local/share/themes/Greige/labwc/close-active.svg
	.local/state/greige/install-manifest
)

# 1. A dry run changes nothing.
before="$(snapshot)"
run install --allow-dirty --dry-run || fail "dry-run install exited non-zero: $(tail -n1 "$tmp/out.log")"
[[ "$(snapshot)" == "$before" ]] || fail "dry-run install changed files"

# 2. A user's own labwc config is backed up, not overwritten.
mkdir -p "$fake_home/.config/labwc"
echo "my own rc.xml" >"$fake_home/.config/labwc/rc.xml"
run install --allow-dirty || fail "install exited non-zero: $(tail -n1 "$tmp/out.log")"
for f in "${expected[@]}"; do
	[[ -f "$fake_home/$f" ]] || fail "install didn't write $f"
done
[[ "$(cat "$fake_home/.config/labwc/rc.xml.greige-backup" 2>/dev/null)" == "my own rc.xml" ]] ||
	fail "existing rc.xml wasn't backed up"
grep -q "^QS_CONFIG_PATH=$fake_home/.local/share/greige/shell$" "$fake_home/.config/labwc/environment" ||
	fail "environment doesn't point QS_CONFIG_PATH at the installed shell"
[[ -x "$fake_home/.config/labwc/autostart" ]] || fail "autostart isn't executable"
[[ -d "$fake_home/.config/greige" ]] || fail "install didn't create the config folder"
[[ ! -e "$fake_home/.local/share/greige/shell/.qmlls.ini" ]] || fail "editor file .qmlls.ini was installed"
if grep -qE '@[A-Za-z][A-Za-z0-9]*@' "$fake_home/.config/labwc/rc.xml"; then
	fail "installed rc.xml still has placeholders"
fi

# 3. Installing again is clean: same files, no backups of its own files.
first="$(snapshot)"
run install --allow-dirty || fail "second install exited non-zero: $(tail -n1 "$tmp/out.log")"
[[ "$(snapshot)" == "$first" ]] || fail "second install changed the result"
[[ ! -e "$fake_home/.config/labwc/rc.xml.greige-backup.greige-backup" ]] || fail "second install backed up its own file"

# 4. A directory Greige doesn't own is never replaced.
other_home="$tmp/other"
mkdir -p "$other_home/.local/share/greige/shell"
echo "not greige" >"$other_home/.local/share/greige/shell/keep"
if env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u XDG_STATE_HOME HOME="$other_home" \
	"$repo/scripts/install" --no-reload --allow-dirty >"$tmp/out.log" 2>&1; then
	fail "install replaced a shell directory it didn't create"
fi
[[ -f "$other_home/.local/share/greige/shell/keep" ]] || fail "foreign shell directory was touched"

# 5. Uninstall removes everything and restores the user's file. A user's config.json is
# never touched.
mkdir -p "$fake_home/.config/greige"
echo '{"version": 1}' >"$fake_home/.config/greige/config.json"
run uninstall || fail "uninstall exited non-zero: $(tail -n1 "$tmp/out.log")"
left="$(snapshot)"
[[ "$left" == "./.config/
./.config/greige/
./.config/greige/config.json $(echo '{"version": 1}' | sha256sum | cut -c1-16)
./.config/labwc/
./.config/labwc/rc.xml $(echo "my own rc.xml" | sha256sum | cut -c1-16)
./.local/
./.local/share/
./.local/state/" ]] || fail "uninstall left something behind or didn't restore rc.xml:
$left"

# 6. Uninstall without an install fails cleanly.
if run uninstall; then
	fail "uninstall without a manifest succeeded"
fi

if ((failures > 0)); then
	echo "test-install: $failures failure(s)" >&2
	exit 1
fi
echo "test-install: all install/uninstall checks passed"
