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

# Runs scripts/$2 with HOME=$1 and the remaining arguments.
run_in() {
	local home="$1" script="$2"
	shift 2
	env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u XDG_STATE_HOME -u XDG_CACHE_HOME HOME="$home" \
		"$repo/scripts/$script" --no-reload "$@" >"$tmp/out.log" 2>&1
}

# Prints every file, symlink and directory under $1 (default: the fake HOME), with a
# checksum for files and the target for symlinks.
snapshot() {
	(cd "${1:-$fake_home}" && find . -mindepth 1 | sort | while read -r p; do
		if [[ -L "$p" ]]; then
			printf '%s -> %s\n' "$p" "$(readlink "$p")"
		elif [[ -f "$p" ]]; then
			printf '%s %s\n' "$p" "$(sha256sum <"$p" | cut -c1-16)"
		else
			printf '%s/\n' "$p"
		fi
	done)
}

# Makes a new empty HOME under the temp dir and prints its path.
new_home() {
	local home="$tmp/$1"
	mkdir -p "$home"
	printf '%s\n' "$home"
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
	.config/systemd/user/kiri-session.target
	.config/systemd/user/kiri-shell.service
	.local/share/kiri-shell/shell/shell.qml
	.local/share/kiri-shell/share-picker
	.local/share/themes/Greige/labwc/themerc
	.local/share/themes/Greige/labwc/close-active.svg
	.local/state/kiri-shell/install-manifest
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
[[ "$(cat "$fake_home/.config/labwc/rc.xml.kiri-backup" 2>/dev/null)" == "my own rc.xml" ]] ||
	fail "existing rc.xml wasn't backed up"
grep -q "^QS_CONFIG_PATH=$fake_home/.local/share/kiri-shell/shell$" "$fake_home/.config/labwc/environment" ||
	fail "environment doesn't point QS_CONFIG_PATH at the installed shell"
grep -qx 'KIRI_APP_LAUNCHER=uwsm' "$fake_home/.config/labwc/environment" ||
	fail "environment doesn't tell the shell to launch apps through uwsm"
for app in dolphin lab-sensible-terminal; do
	grep -q "command=\"uwsm app -t service -- $app\"" "$fake_home/.config/labwc/rc.xml" ||
		fail "installed rc.xml doesn't launch $app through uwsm"
done
[[ -x "$fake_home/.config/labwc/autostart" ]] || fail "autostart isn't executable"
[[ -x "$fake_home/.local/share/kiri-shell/share-picker" ]] || fail "the share picker isn't executable"
grep -qx "chooser_cmd=$fake_home/.local/share/kiri-shell/share-picker" "$fake_home/.config/xdg-desktop-portal-wlr/labwc" ||
	fail "xdpw's chooser isn't the installed share picker"
[[ -d "$fake_home/.config/kiri-shell" ]] || fail "install didn't create the config folder"
[[ ! -e "$fake_home/.local/share/kiri-shell/shell/.qmlls.ini" ]] || fail "editor file .qmlls.ini was installed"
if grep -qE '@[A-Za-z][A-Za-z0-9]*@' "$fake_home/.config/labwc/rc.xml"; then
	fail "installed rc.xml still has placeholders"
fi

# 3. Installing again is clean: same files, no backups of its own files.
first="$(snapshot)"
run install --allow-dirty || fail "second install exited non-zero: $(tail -n1 "$tmp/out.log")"
[[ "$(snapshot)" == "$first" ]] || fail "second install changed the result"
[[ ! -e "$fake_home/.config/labwc/rc.xml.kiri-backup.kiri-backup" ]] || fail "second install backed up its own file"

# 4. A directory Greige doesn't own is never replaced, and the refusal comes before any
# change: the user's rc.xml isn't backed up and no manifest is written.
other_home="$(new_home other)"
mkdir -p "$other_home/.local/share/themes/Greige" "$other_home/.config/labwc"
echo "my own rc.xml" >"$other_home/.config/labwc/rc.xml"
before="$(snapshot "$other_home")"
if run_in "$other_home" install --allow-dirty; then
	fail "install replaced a theme directory it didn't create"
fi
[[ "$(snapshot "$other_home")" == "$before" ]] || fail "a refused install changed files:
$(snapshot "$other_home")"

# 5. Uninstall removes everything and restores the user's file. A user's config.json is
# never touched.
mkdir -p "$fake_home/.config/kiri-shell"
echo '{"version": 1}' >"$fake_home/.config/kiri-shell/config.json"
run uninstall || fail "uninstall exited non-zero: $(tail -n1 "$tmp/out.log")"
left="$(snapshot)"
[[ "$left" == "./.config/
./.config/kiri-shell/
./.config/kiri-shell/config.json $(echo '{"version": 1}' | sha256sum | cut -c1-16)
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

# 7. An install that stopped halfway: its manifest lists a backup of rc.xml that was never
# made (rc.xml is still the user's) and an autostart it did install.
half_manifest() {
	local home="$1"
	mkdir -p "$home/.local/state/kiri-shell" "$home/.config/labwc"
	echo "my own rc.xml" >"$home/.config/labwc/rc.xml"
	echo "greige autostart" >"$home/.config/labwc/autostart"
	printf 'file\t%s\nbackup\t%s\t%s\nfile\t%s\ncreated\t%s\n' \
		"$home/.config/labwc/rc.xml" "$home/.config/labwc/rc.xml" "$home/.config/labwc/rc.xml.kiri-backup" \
		"$home/.config/labwc/autostart" "$home/.local/state/kiri-shell" >"$home/.local/state/kiri-shell/install-manifest"
}
half_home="$(new_home half)"
half_manifest "$half_home"
run_in "$half_home" uninstall || fail "uninstall after a half install exited non-zero: $(tail -n1 "$tmp/out.log")"
[[ "$(cat "$half_home/.config/labwc/rc.xml" 2>/dev/null)" == "my own rc.xml" ]] ||
	fail "uninstall after a half install deleted the user's rc.xml"
[[ ! -e "$half_home/.config/labwc/autostart" ]] || fail "uninstall after a half install left autostart"
# Finishing the half install instead must still back up the user's rc.xml.
half2_home="$(new_home half2)"
half_manifest "$half2_home"
run_in "$half2_home" install --allow-dirty || fail "install after a half install exited non-zero: $(tail -n1 "$tmp/out.log")"
[[ "$(cat "$half2_home/.config/labwc/rc.xml.kiri-backup" 2>/dev/null)" == "my own rc.xml" ]] ||
	fail "install after a half install didn't back up the user's rc.xml"
run_in "$half2_home" uninstall || fail "uninstall after finishing a half install exited non-zero"
[[ "$(cat "$half2_home/.config/labwc/rc.xml" 2>/dev/null)" == "my own rc.xml" ]] ||
	fail "the user's rc.xml wasn't restored after finishing a half install"

# 8. A damaged manifest naming a file Greige doesn't install is refused by both scripts,
# and the file survives.
bad_home="$(new_home bad)"
run_in "$bad_home" install --allow-dirty || fail "install into bad_home exited non-zero"
mkdir -p "$bad_home/.ssh"
echo "secret" >"$bad_home/.ssh/id_ed25519"
printf 'file\t%s\n' "$bad_home/.ssh/id_ed25519" >>"$bad_home/.local/state/kiri-shell/install-manifest"
if run_in "$bad_home" uninstall; then fail "uninstall accepted a manifest naming ~/.ssh/id_ed25519"; fi
if run_in "$bad_home" install --allow-dirty; then fail "install accepted a manifest naming ~/.ssh/id_ed25519"; fi
[[ -f "$bad_home/.ssh/id_ed25519" ]] || fail "a damaged manifest got a file outside the install deleted"

# 9. A directory that existed before the install stays after uninstall, even when empty.
kept_home="$(new_home kept)"
mkdir -p "$kept_home/.config/systemd/user"
run_in "$kept_home" install --allow-dirty || fail "install into kept_home exited non-zero"
run_in "$kept_home" uninstall || fail "uninstall from kept_home exited non-zero"
[[ -d "$kept_home/.config/systemd/user" ]] || fail "uninstall removed a directory it didn't create"

# 10. A dangling symlink in the way is backed up and restored as the same symlink.
link_home="$(new_home link)"
mkdir -p "$link_home/.config/labwc"
ln -s "$link_home/nowhere" "$link_home/.config/labwc/rc.xml"
run_in "$link_home" install --allow-dirty || fail "install over a dangling symlink exited non-zero"
run_in "$link_home" uninstall || fail "uninstall after a dangling symlink exited non-zero"
[[ -L "$link_home/.config/labwc/rc.xml" && "$(readlink "$link_home/.config/labwc/rc.xml")" == "$link_home/nowhere" ]] ||
	fail "a dangling symlink wasn't restored"

if ((failures > 0)); then
	echo "test-install: $failures failure(s)" >&2
	exit 1
fi
echo "test-install: all install/uninstall checks passed"
