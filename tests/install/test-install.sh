#!/usr/bin/env bash
# test-install.sh: runs scripts/install and scripts/uninstall against a throwaway HOME and
# checks what they write, back up, restore and remove, the app settings included.
# scripts/check runs it. It never sees the real home or session: every run starts from an
# empty environment with HOME in a temporary directory, its own D-Bus (so KDE's change
# notices reach no real app), GSettings in a key file under that HOME (never the real
# dconf), no display, and --no-reload keeps it away from the systemd user manager. The real
# settings files are compared before and after to prove it.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp:?}"' EXIT
fake_home="$tmp/home"
mkdir -p "$fake_home" "$tmp/runtime"
chmod 700 "$tmp/runtime"
failures=0

# The real files the settings live in, read only, to check nothing here changed them.
real_settings=(
	"$HOME/.config/kdeglobals" "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"
	"$HOME/.config/dconf/user" "$HOME/.config/ghostty/config" "$HOME/.config/ghostty/config.ghostty"
)
real_state() {
	local f
	for f in "${real_settings[@]}"; do
		if [[ -e "$f" ]]; then sha256sum "$f"; else echo "missing $f"; fi
	done
}
real_before="$(real_state)"

# Prints a failure and counts it.
fail() {
	printf 'test-install: FAIL: %s\n' "$*" >&2
	failures=$((failures + 1))
}

# Runs a command with HOME=$1, isolated as the header says.
isolated() {
	local home="$1"
	shift
	env -i PATH="$PATH" LANG=C.UTF-8 HOME="$home" XDG_RUNTIME_DIR="$tmp/runtime" XDG_CONFIG_DIRS=/etc/xdg \
		QT_QPA_PLATFORM=offscreen GSETTINGS_BACKEND=keyfile \
		dbus-run-session -- "$@"
}

# Runs scripts/$1 with the fake HOME and the given arguments.
run() {
	run_in "$fake_home" "$@"
}

# Runs scripts/$2 with HOME=$1 and the remaining arguments.
run_in() {
	local home="$1" script="$2"
	shift 2
	isolated "$home" "$repo/scripts/$script" --no-reload "$@" >"$tmp/out.log" 2>&1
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
	.config/systemd/user/kiri-displays.service
	.local/share/applications/kiri-display-layout.desktop
	.local/share/kiri-shell/shell/shell.qml
	.local/share/kiri-shell/share-picker
	.local/share/themes/Kiri/labwc/themerc
	.local/share/themes/Kiri/labwc/close-active.svg
	.local/share/themes/Kiri/gtk-3.0/gtk.css
	.local/share/themes/Kiri/gtk-4.0/gtk.css
	.local/share/icons/Kiri/index.theme
	.local/share/icons/Kiri/scalable/places/folder-download.svg
	.local/share/color-schemes/Kiri.colors
	.config/ghostty/themes/Kiri
	.local/share/themes/KiriDusk/labwc/themerc
	.local/share/themes/KiriDusk/labwc/close-active.svg
	.local/share/themes/KiriDusk/gtk-3.0/gtk.css
	.local/share/themes/KiriDusk/gtk-4.0/gtk.css
	.local/share/icons/KiriDusk/index.theme
	.local/share/color-schemes/KiriDusk.colors
	.config/ghostty/themes/KiriDusk
	.local/share/kiri-shell/scripts/kiri-appearance
	.local/share/kiri-shell/scripts/kiri-displays
	.local/share/kiri-shell/scripts/kiri-icons
	.local/share/kiri-shell/scripts/lib/settings.sh
	.local/share/kiri-shell/scripts/lib/png.py
	.local/state/kiri-shell/install-manifest
)

# Settings files uninstall may leave behind, emptied of Kiri's values: they're the user's
# (or would have been made by their desktop), not Kiri's. Section 11 checks their content.
settings_left='^\./\.config/(kdeglobals|gtk-[34]\.0/|gtk-[34]\.0/settings\.ini|glib-2\.0/.*|ghostty/|ghostty/config\.ghostty) '
settings_dirs='^\./\.config/(gtk-[34]\.0|glib-2\.0(/settings)?|ghostty)/$'


# 1. A dry run changes nothing. (The key-file GSettings backend makes its folder even to read
# a value, which dconf, the real backend, doesn't; it's made here first.)
mkdir -p "$fake_home/.config/glib-2.0/settings"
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
grep -qx 'QT_QPA_PLATFORMTHEME=kde' "$fake_home/.config/labwc/environment" ||
	fail "environment doesn't give Qt apps KDE's platform theme"
grep -qx 'XCURSOR_THEME=breeze_cursors' "$fake_home/.config/labwc/environment" ||
	fail "environment doesn't set the pointer theme"
grep -qx 'UnsetEnvironment=QT_QPA_PLATFORMTHEME' "$fake_home/.config/systemd/user/kiri-shell.service" ||
	fail "the shell's unit doesn't keep KDE's platform theme out of the shell"
for app in dolphin ghostty; do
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

# The shell is told where the installed kiri-icons is, and that copy runs: it finds the
# library it imports next to it.
icons="$fake_home/.local/share/kiri-shell/scripts/kiri-icons"
grep -qx "KIRI_ICONS=$icons" "$fake_home/.config/labwc/environment" ||
	fail "the installed environment doesn't point KIRI_ICONS at the installed kiri-icons"
icon_style='{"size":16,"grid":40,"ink":{"Kiri":"#000000","Dusk":"#FFFFFF"},"font":"Noto Sans","fontWeight":700,"letterSize":[0.75,0.6],"containers":{"circle":{"path":"M2 20h36z","glyph":[7,7,26,26]},"screen":{"path":"M2 20h36z","glyph":[7,7,26,26]},"page":{"path":"M2 20h36z","glyph":[7,7,26,26]},"tool":{"path":"M2 20h36z","glyph":[7,7,26,26]}}}'
if ! isolated "$fake_home" "$icons" render --cache "$tmp/icon-cache" --style "$icon_style" '{"key":"k","letters":true,"name":"Kiri"}' >"$tmp/out.log" 2>&1 ||
	! grep -q '"how": "initials (asked for)"' "$tmp/out.log"; then
	fail "the installed kiri-icons doesn't run: $(tail -n1 "$tmp/out.log")"
fi
rm -rf "${tmp:?}/icon-cache"

# The shell finds kiri-displays next to itself to save the display layout
# (src/services/DisplayLayout.qml).
[[ -x "$fake_home/.local/share/kiri-shell/shell/../scripts/kiri-displays" ]] ||
	fail "kiri-displays isn't next to the installed shell, where it looks for it"

# The launcher entry runs the installed kiri-displays.
grep -qx "Exec=\"$fake_home/.local/share/kiri-shell/scripts/kiri-displays\" save" "$fake_home/.local/share/applications/kiri-display-layout.desktop" ||
	fail "the display layout entry doesn't run the installed kiri-displays"

# 3. Installing again is clean: same files, no backups of its own files.
first="$(snapshot)"
run install --allow-dirty || fail "second install exited non-zero: $(tail -n1 "$tmp/out.log")"
[[ "$(snapshot)" == "$first" ]] || fail "second install changed the result"
[[ ! -e "$fake_home/.config/labwc/rc.xml.kiri-backup.kiri-backup" ]] || fail "second install backed up its own file"

# 4. A directory Kiri doesn't own is never replaced, and the refusal comes before any
# change: the user's rc.xml isn't backed up and no manifest is written.
other_home="$(new_home other)"
mkdir -p "$other_home/.local/share/themes/Kiri" "$other_home/.config/labwc"
echo "my own rc.xml" >"$other_home/.config/labwc/rc.xml"
before="$(snapshot "$other_home")"
if run_in "$other_home" install --allow-dirty; then
	fail "install replaced a theme directory it didn't create"
fi
[[ "$(snapshot "$other_home")" == "$before" ]] || fail "a refused install changed files:
$(snapshot "$other_home")"

# 5. Uninstall removes everything and restores the user's file. A user's config.json is
# never touched. A layout kiri-displays saved goes too: kanshi's config as Kiri wrote it
# (its checksum matches the record) and the layouts, and so do the app icons the shell
# converted; the rest of the cache folder stays.
mkdir -p "$fake_home/.config/kiri-shell" "$fake_home/.config/kanshi"
echo '{"version": 1}' >"$fake_home/.config/kiri-shell/config.json"
printf 'profile kiri-1 {\n}\n' >"$fake_home/.config/kanshi/config"
sha256sum <"$fake_home/.config/kanshi/config" | cut -d' ' -f1 >"$fake_home/.local/state/kiri-shell/kanshi-config.sha256"
echo '{"version": 1, "layouts": {}}' >"$fake_home/.local/state/kiri-shell/displays.json"
mkdir -p "$fake_home/.cache/kiri-shell/icons" "$fake_home/.cache/other"
echo icon >"$fake_home/.cache/kiri-shell/icons/a-Kiri.png"
run uninstall || fail "uninstall exited non-zero: $(tail -n1 "$tmp/out.log")"
left="$(snapshot | grep -vE "$settings_left" | grep -vE "$settings_dirs")"
[[ "$left" == "./.cache/
./.cache/other/
./.config/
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
	echo "kiri autostart" >"$home/.config/labwc/autostart"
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

# 8. A damaged manifest naming a file Kiri doesn't install is refused by both scripts,
# and the file survives.
bad_home="$(new_home bad)"
run_in "$bad_home" install --allow-dirty || fail "install into bad_home exited non-zero"
mkdir -p "$bad_home/.ssh"
echo "secret" >"$bad_home/.ssh/id_ed25519"
printf 'file\t%s\n' "$bad_home/.ssh/id_ed25519" >>"$bad_home/.local/state/kiri-shell/install-manifest"
if run_in "$bad_home" uninstall; then fail "uninstall accepted a manifest naming ~/.ssh/id_ed25519"; fi
if run_in "$bad_home" install --allow-dirty; then fail "install accepted a manifest naming ~/.ssh/id_ed25519"; fi
[[ -f "$bad_home/.ssh/id_ed25519" ]] || fail "a damaged manifest got a file outside the install deleted"

# 9. A directory that existed before the install stays after uninstall, even when empty. A
# kanshi config of the user's own stays too.
kept_home="$(new_home kept)"
mkdir -p "$kept_home/.config/systemd/user" "$kept_home/.config/kanshi"
echo "profile mine {}" >"$kept_home/.config/kanshi/config"
run_in "$kept_home" install --allow-dirty || fail "install into kept_home exited non-zero"
run_in "$kept_home" uninstall || fail "uninstall from kept_home exited non-zero"
[[ -d "$kept_home/.config/systemd/user" ]] || fail "uninstall removed a directory it didn't create"
grep -qx "profile mine {}" "$kept_home/.config/kanshi/config" || fail "uninstall removed or changed the user's own kanshi config"

# 10. A dangling symlink in the way is backed up and restored as the same symlink.
link_home="$(new_home link)"
mkdir -p "$link_home/.config/labwc"
ln -s "$link_home/nowhere" "$link_home/.config/labwc/rc.xml"
run_in "$link_home" install --allow-dirty || fail "install over a dangling symlink exited non-zero"
run_in "$link_home" uninstall || fail "uninstall after a dangling symlink exited non-zero"
[[ -L "$link_home/.config/labwc/rc.xml" && "$(readlink "$link_home/.config/labwc/rc.xml")" == "$link_home/nowhere" ]] ||
	fail "a dangling symlink wasn't restored"

# 11. App settings: install sets Kiri's, keeping what was there; a second install keeps the
# first record; uninstall puts each back, except one the user changed since; and every
# other line in those files survives.
if command -v plasma-apply-colorscheme >/dev/null && command -v ghostty >/dev/null; then
	set_home="$(new_home settings)"
	mkdir -p "$set_home/.config/kdedefaults" "$set_home/.config/gtk-3.0" "$set_home/.config/ghostty"
	printf '[General]\nColorScheme=BreezeDark\n\n[Icons]\nTheme=breeze-dark\n' >"$set_home/.config/kdedefaults/kdeglobals"
	printf '[KDE]\nSingleClick=false\n' >"$set_home/.config/kdeglobals"
	printf '[Settings]\ngtk-application-prefer-dark-theme=true\ngtk-font-name=Noto Sans,  10\ngtk-theme-name=Breeze\n' \
		>"$set_home/.config/gtk-3.0/settings.ini"
	printf 'theme = Catppuccin Mocha\nfont-size = 12\n' >"$set_home/.config/ghostty/config"
	isolated "$set_home" gsettings set org.gnome.desktop.interface gtk-theme Breeze
	# Reads key $3 of group $2 in file $1 (relative to the settings HOME), or "<none>".
	conf() {
		kreadconfig6 --file "$set_home/$1" --group "$2" --key "$3" --default "<none>"
	}
	gs() {
		isolated "$set_home" gsettings get org.gnome.desktop.interface "$1"
	}
	popup_rgb="$(python3 -B -c 'import sys; h=sys.argv[1].lstrip("#"); print(",".join(str(int(h[i:i+2],16)) for i in (0,2,4)))' \
		"$(sed -nE 's/.*property color popupKiri: "(#[0-9A-Fa-f]{6})".*/\1/p' "$repo/src/theme/Tokens.qml")")"
	dark_view="$(kreadconfig6 --file /usr/share/color-schemes/BreezeDark.colors --group Colors:View --key BackgroundNormal)"

	# The GTK theme is set only with adw-gtk3 there to build on (an import GTK can't find
	# leaves apps unstyled).
	gtk_theme=Breeze
	[[ -f /usr/share/themes/adw-gtk3/gtk-3.0/gtk.css && -f /usr/share/themes/adw-gtk3/gtk-4.0/gtk.css ]] && gtk_theme=Kiri
	run_in "$set_home" install --allow-dirty || fail "settings install exited non-zero: $(tail -n1 "$tmp/out.log")"
	[[ "$(conf .config/kdeglobals General ColorScheme)" == Kiri ]] || fail "install didn't set the KDE colour scheme"
	[[ "$(conf .config/kdeglobals Colors:View BackgroundNormal)" == "$popup_rgb" ]] ||
		fail "install didn't apply Kiri's colours: $(conf .config/kdeglobals Colors:View BackgroundNormal)"
	[[ "$(conf .config/kdeglobals Icons Theme)" == Kiri ]] || fail "install didn't set the KDE icon theme"
	[[ "$(conf .config/kdeglobals KDE SingleClick)" == false ]] || fail "install lost another kdeglobals setting"
	[[ "$(conf .config/gtk-3.0/settings.ini Settings gtk-theme-name)" == "$gtk_theme" ]] ||
		fail "the GTK 3 theme after install isn't $gtk_theme"
	[[ "$(conf .config/gtk-3.0/settings.ini Settings gtk-application-prefer-dark-theme)" == false ]] ||
		fail "install didn't turn off GTK's dark preference"
	[[ "$(conf .config/gtk-3.0/settings.ini Settings gtk-font-name)" == "Noto Sans,  10" ]] || fail "install lost the GTK font"
	[[ "$(conf .config/gtk-4.0/settings.ini Settings gtk-icon-theme-name)" == Kiri ]] || fail "install didn't set the GTK 4 icons"
	[[ "$(gs gtk-theme)" == "'$gtk_theme'" ]] || fail "GSettings' GTK theme after install isn't $gtk_theme: $(gs gtk-theme)"
	[[ "$(gs color-scheme)" == "'prefer-light'" ]] || fail "install didn't set libadwaita's light scheme"
	[[ "$(cat "$set_home/.config/ghostty/config")" == $'theme = light:Kiri,dark:KiriDusk\nfont-size = 12' ]] ||
		fail "install didn't set Ghostty's theme alone: $(cat "$set_home/.config/ghostty/config")"
	grep -qx $'setting\tghostty.theme\t=Catppuccin Mocha' "$set_home/.local/state/kiri-shell/install-manifest" ||
		fail "the manifest doesn't remember Ghostty's theme"
	grep -qx $'setting\tkde.colorScheme\t-BreezeDark' "$set_home/.local/state/kiri-shell/install-manifest" ||
		fail "the manifest doesn't remember the colour scheme came from Plasma's defaults"

	run_in "$set_home" install --allow-dirty || fail "second settings install exited non-zero"
	grep -qx $'setting\tgtk3.preferDark\t=true' "$set_home/.local/state/kiri-shell/install-manifest" ||
		fail "a second install forgot GTK's dark preference from before the first"

	# Dusk, as the shell switches it with the installed kiri-appearance: what Kiri set follows,
	# labwc's window theme too; a reinstall keeps Dusk; back to Kiri and to Dusk again, so the
	# uninstall below starts from Dusk.
	appearance="$set_home/.local/share/kiri-shell/scripts/kiri-appearance"
	dusk_rgb="$(python3 -B -c 'import sys; h=sys.argv[1].lstrip("#"); print(",".join(str(int(h[i:i+2],16)) for i in (0,2,4)))' \
		"$(sed -nE 's/.*property color popupDusk: "(#[0-9A-Fa-f]{6})".*/\1/p' "$repo/src/theme/Tokens.qml")")"
	dusk_gtk=Breeze
	[[ "$gtk_theme" == Kiri ]] && dusk_gtk=KiriDusk
	rc="$set_home/.config/labwc/rc.xml"
	isolated "$set_home" "$appearance" Dusk >"$tmp/out.log" 2>&1 || fail "kiri-appearance Dusk exited non-zero: $(tail -n1 "$tmp/out.log")"
	[[ "$(conf .config/kdeglobals General ColorScheme)" == KiriDusk ]] || fail "Dusk didn't set the KDE colour scheme"
	[[ "$(conf .config/kdeglobals Colors:View BackgroundNormal)" == "$dusk_rgb" ]] || fail "Dusk didn't apply its colours"
	[[ "$(conf .config/kdeglobals Icons Theme)" == KiriDusk ]] || fail "Dusk didn't set the KDE icon theme"
	[[ "$(conf .config/gtk-3.0/settings.ini Settings gtk-theme-name)" == "$dusk_gtk" ]] || fail "the GTK 3 theme in Dusk isn't $dusk_gtk"
	[[ "$(conf .config/gtk-3.0/settings.ini Settings gtk-application-prefer-dark-theme)" == true ]] ||
		fail "Dusk didn't turn on GTK's dark preference"
	[[ "$(gs color-scheme)" == "'prefer-dark'" ]] || fail "Dusk didn't set libadwaita's dark scheme"
	grep -q '<name>KiriDusk</name>' "$rc" || fail "Dusk didn't switch labwc's window theme"
	[[ "$(cat "$set_home/.config/ghostty/config")" == $'theme = light:Kiri,dark:KiriDusk\nfont-size = 12' ]] ||
		fail "Dusk changed Ghostty's theme line, which follows the system by itself"
	run_in "$set_home" install --allow-dirty || fail "install in Dusk exited non-zero: $(tail -n1 "$tmp/out.log")"
	[[ "$(conf .config/kdeglobals General ColorScheme)" == KiriDusk ]] || fail "a reinstall switched Dusk back"
	grep -qx $'setting\tgtk3.preferDark\t=true' "$set_home/.local/state/kiri-shell/install-manifest" ||
		fail "a reinstall in Dusk lost GTK's dark preference from before the first install"
	isolated "$set_home" "$appearance" Kiri >"$tmp/out.log" 2>&1 || fail "kiri-appearance Kiri exited non-zero: $(tail -n1 "$tmp/out.log")"
	[[ "$(conf .config/kdeglobals General ColorScheme)" == Kiri &&
		"$(conf .config/gtk-3.0/settings.ini Settings gtk-application-prefer-dark-theme)" == false ]] ||
		fail "switching back to Kiri didn't restore Kiri's settings"
	grep -q '<name>Kiri</name>' "$rc" || fail "switching back didn't restore labwc's window theme"
	isolated "$set_home" "$appearance" Neon >"$tmp/out.log" 2>&1 && fail "kiri-appearance accepted an unknown theme"
	# A setting the user changed themselves stays as it is.
	isolated "$set_home" kwriteconfig6 --file "$set_home/.config/gtk-4.0/settings.ini" --group Settings --key gtk-icon-theme-name Papirus
	isolated "$set_home" "$appearance" Dusk >"$tmp/out.log" 2>&1 || fail "the second Dusk switch exited non-zero"
	[[ "$(conf .config/gtk-4.0/settings.ini Settings gtk-icon-theme-name)" == Papirus ]] ||
		fail "Dusk changed an icon theme the user picked"
	# An install over Phase 7 or 8, whose Ghostty theme was Kiri alone, moves it to today's
	# and keeps the theme from before the first install.
	sed -i 's/^theme = .*$/theme = Kiri/' "$set_home/.config/ghostty/config"
	run_in "$set_home" install --allow-dirty || fail "install over the old Ghostty theme exited non-zero: $(tail -n1 "$tmp/out.log")"
	[[ "$(cat "$set_home/.config/ghostty/config")" == $'theme = light:Kiri,dark:KiriDusk\nfont-size = 12' ]] ||
		fail "install didn't move the old Ghostty theme to today's: $(cat "$set_home/.config/ghostty/config")"
	grep -qx $'setting\tghostty.theme\t=Catppuccin Mocha' "$set_home/.local/state/kiri-shell/install-manifest" ||
		fail "install over the old Ghostty theme lost the user's own"
	# A dark colour scheme picked in Plasma: its GTK sync sets the GTK theme and the dark
	# preference, and switching to Kiri leaves both. Only with adw-gtk3, without which Kiri
	# sets no GTK theme.
	if [[ "$gtk_theme" == Kiri ]]; then
		isolated "$set_home" "$appearance" Kiri >"$tmp/out.log" 2>&1 || fail "kiri-appearance Kiri exited non-zero"
		isolated "$set_home" kwriteconfig6 --file "$set_home/.config/gtk-3.0/settings.ini" --group Settings --key gtk-theme-name Breeze
		isolated "$set_home" kwriteconfig6 --file "$set_home/.config/gtk-3.0/settings.ini" --group Settings --key gtk-application-prefer-dark-theme true
		isolated "$set_home" "$appearance" Kiri >"$tmp/out.log" 2>&1 || fail "kiri-appearance Kiri exited non-zero"
		[[ "$(conf .config/gtk-3.0/settings.ini Settings gtk-application-prefer-dark-theme)" == true ]] ||
			fail "switching to Kiri undid a dark preference that went with the user's own GTK theme"
	fi

	# The user picks another terminal theme after the install: uninstall leaves it.
	sed -i 's/^theme = .*$/theme = Nord/' "$set_home/.config/ghostty/config"
	run_in "$set_home" uninstall || fail "settings uninstall exited non-zero: $(tail -n1 "$tmp/out.log")"
	[[ "$(conf .config/kdeglobals General ColorScheme)" == "<none>" ]] ||
		fail "uninstall didn't hand the colour scheme back to Plasma's defaults"
	[[ "$(conf .config/kdeglobals Colors:View BackgroundNormal)" == "$dark_view" ]] ||
		fail "uninstall didn't put Breeze Dark's colours back"
	[[ "$(conf .config/kdeglobals Icons Theme)" == "<none>" ]] || fail "uninstall didn't hand the icon theme back"
	[[ "$(conf .config/kdeglobals KDE SingleClick)" == false ]] || fail "uninstall lost another kdeglobals setting"
	[[ "$(conf .config/gtk-3.0/settings.ini Settings gtk-theme-name)" == Breeze ]] || fail "uninstall didn't put the GTK theme back"
	[[ "$(conf .config/gtk-3.0/settings.ini Settings gtk-application-prefer-dark-theme)" == true ]] ||
		fail "uninstall didn't put GTK's dark preference back"
	[[ "$(conf .config/gtk-4.0/settings.ini Settings gtk-theme-name)" == "<none>" ]] ||
		fail "uninstall left a GTK 4 theme that wasn't there before"
	[[ "$(gs gtk-theme)" == "'Breeze'" ]] || fail "uninstall didn't put GSettings' GTK theme back: $(gs gtk-theme)"
	[[ "$(cat "$set_home/.config/ghostty/config")" == $'theme = Nord\nfont-size = 12' ]] ||
		fail "uninstall changed a theme the user picked after the install"
	[[ ! -e "$set_home/.local/share/icons/Kiri" && ! -e "$set_home/.local/share/color-schemes/Kiri.colors" ]] ||
		fail "uninstall left the icon theme or colour scheme"
	[[ ! -e "$set_home/.local/share/icons/KiriDusk" && ! -e "$set_home/.local/share/themes/KiriDusk" ]] ||
		fail "uninstall left the Dusk themes"

	# A setting that can't be put back (its old scheme is gone) stays in the manifest, the
	# rest of the uninstall still happens, and a later uninstall can finish it.
	fail_home="$(new_home settings-fail)"
	run_in "$fail_home" install --allow-dirty || fail "install into fail_home exited non-zero"
	manifest="$fail_home/.local/state/kiri-shell/install-manifest"
	sed -i -E $'s/^setting\tkde.colorScheme\t.*/setting\tkde.colorScheme\t=NoSuchScheme/' "$manifest"
	run_in "$fail_home" uninstall || fail "uninstall with a scheme that's gone exited non-zero: $(tail -n1 "$tmp/out.log")"
	[[ "$(cat "$manifest" 2>/dev/null)" == $'setting\tkde.colorScheme\t=NoSuchScheme' ]] ||
		fail "uninstall didn't keep just the setting it couldn't put back: $(cat "$manifest" 2>/dev/null)"
	[[ ! -e "$fail_home/.local/share/kiri-shell/shell" ]] || fail "a failed setting stopped the rest of the uninstall"
	sed -i -E $'s/=NoSuchScheme$/-BreezeLight/' "$manifest"
	run_in "$fail_home" uninstall || fail "the second uninstall exited non-zero: $(tail -n1 "$tmp/out.log")"
	[[ ! -e "$manifest" ]] || fail "the second uninstall didn't finish"

	# With a theme line in both of Ghostty's files, the one Ghostty reads last
	# (config.ghostty) gets Kiri's.
	ghost_home="$(new_home settings-ghostty)"
	mkdir -p "$ghost_home/.config/ghostty"
	echo "theme = A" >"$ghost_home/.config/ghostty/config"
	echo "theme = B" >"$ghost_home/.config/ghostty/config.ghostty"
	run_in "$ghost_home" install --allow-dirty || fail "install into ghost_home exited non-zero"
	[[ "$(cat "$ghost_home/.config/ghostty/config.ghostty")" == "theme = light:Kiri,dark:KiriDusk" &&
		"$(cat "$ghost_home/.config/ghostty/config")" == "theme = A" ]] ||
		fail "install didn't set the theme in config.ghostty alone"
	run_in "$ghost_home" uninstall || fail "uninstall from ghost_home exited non-zero"
	[[ "$(cat "$ghost_home/.config/ghostty/config.ghostty")" == "theme = B" ]] ||
		fail "uninstall didn't put config.ghostty's theme back"
else
	echo "test-install: SKIPPED: app settings, plasma-apply-colorscheme or ghostty is not installed" >&2
fi

# 12. The package (scripts/package-layout) and its per-user half, `kiri setup` (install
# --packaged): only labwc's and the portals' config go in the home, pointing at the
# package's shell; setup over a per-user install takes that install's own copies away and
# keeps its settings record; `kiri reset` leaves the home as it was.
pkg="$tmp/pkg"
"$repo/scripts/package-layout" "$pkg" >"$tmp/out.log" 2>&1 || fail "package-layout failed: $(tail -n1 "$tmp/out.log")"
pkg_root="$pkg/usr/share/kiri-shell"
for f in usr/bin/kiri usr/share/kiri-shell/src/shell.qml usr/share/kiri-shell/scripts/install \
	usr/lib/systemd/user/kiri-shell.service usr/lib/systemd/user/kiri-session.target \
	usr/share/wayland-sessions/kiri.desktop usr/share/themes/Kiri/labwc/themerc usr/share/themes/Kiri/gtk-4.0/gtk.css \
	usr/share/icons/Kiri/index.theme usr/share/color-schemes/Kiri.colors usr/share/ghostty/themes/Kiri \
	usr/share/licenses/kiri-shell/LICENSE usr/share/themes/KiriDusk/labwc/themerc usr/share/themes/KiriDusk/gtk-3.0/gtk.css \
	usr/share/icons/KiriDusk/index.theme usr/share/color-schemes/KiriDusk.colors usr/share/ghostty/themes/KiriDusk \
	usr/share/kiri-shell/scripts/kiri-appearance usr/share/kiri-shell/scripts/kiri-displays \
	usr/share/kiri-shell/scripts/kiri-icons usr/share/kiri-shell/scripts/lib/png.py \
	usr/lib/systemd/user/kiri-displays.service usr/share/applications/kiri-display-layout.desktop; do
	[[ -f "$pkg/$f" ]] || fail "the package lacks /$f"
done
grep -qx 'Exec=/usr/bin/kiri displays save' "$pkg/usr/share/applications/kiri-display-layout.desktop" ||
	fail "the package's display layout entry doesn't run kiri displays save"
grep -q -- '-p /usr/share/kiri-shell/src$' "$pkg/usr/lib/systemd/user/kiri-shell.service" ||
	fail "the package's unit doesn't start the shell from /usr/share/kiri-shell/src"
[[ -z "$(find "$pkg" -path '*/.dev*' -o -name '*.kiri-backup' -o -name '__pycache__')" ]] || fail "the package holds local files"
# Runs the package's kiri command with HOME=$1 and the remaining arguments, its data dirs
# first so KDE's tools find the package's colour scheme.
kiri_in() {
	local home="$1"
	shift
	isolated "$home" env KIRI_ROOT="$pkg_root" XDG_DATA_DIRS="$pkg/usr/share:/usr/share" \
		"$pkg/usr/bin/kiri" "$@" >"$tmp/out.log" 2>&1
}
kiri_in "$fake_home" version && [[ "$(cat "$tmp/out.log")" == "$(cat "$repo/VERSION")" ]] || fail "kiri version doesn't print VERSION"
pkg_home="$(new_home packaged)"
mkdir -p "$pkg_home/.config/glib-2.0/settings"
before="$(snapshot "$pkg_home")"
kiri_in "$pkg_home" setup --dry-run --no-reload || fail "kiri setup --dry-run exited non-zero: $(tail -n1 "$tmp/out.log")"
[[ "$(snapshot "$pkg_home")" == "$before" ]] || fail "kiri setup --dry-run changed files"
kiri_in "$pkg_home" setup --no-reload || fail "kiri setup exited non-zero: $(tail -n1 "$tmp/out.log")"
packaged_files="$(cd "$pkg_home" && find . -type f | grep -vE '^\./\.config/(kdeglobals|gtk-[34]\.0/settings\.ini|glib-2\.0/.*|ghostty/config\.ghostty)$' | LC_ALL=C sort)"
[[ "$packaged_files" == "./.config/labwc/autostart
./.config/labwc/environment
./.config/labwc/rc.xml
./.config/labwc/shutdown
./.config/xdg-desktop-portal-wlr/labwc
./.config/xdg-desktop-portal/labwc-portals.conf
./.local/state/kiri-shell/install-manifest" ]] || fail "kiri setup wrote other files than the per-user config:
$packaged_files"
[[ -d "$pkg_home/.config/kiri-shell" ]] || fail "kiri setup didn't make the config folder"
grep -qx "QS_CONFIG_PATH=$pkg_root/src" "$pkg_home/.config/labwc/environment" ||
	fail "kiri setup's environment doesn't point QS_CONFIG_PATH at the package's shell"
grep -qx "KIRI_APPEARANCE=$pkg_root/scripts/kiri-appearance" "$pkg_home/.config/labwc/environment" ||
	fail "kiri setup's environment doesn't point KIRI_APPEARANCE at the package's script"
grep -qx "KIRI_ICONS=$pkg_root/scripts/kiri-icons" "$pkg_home/.config/labwc/environment" ||
	fail "kiri setup's environment doesn't point KIRI_ICONS at the package's script"
[[ -x "$pkg_root/src/../scripts/kiri-displays" ]] || fail "kiri-displays isn't next to the package's shell"
grep -qx "chooser_cmd=$pkg_root/portals/kiri-share-picker" "$pkg_home/.config/xdg-desktop-portal-wlr/labwc" ||
	fail "kiri setup's portal config doesn't use the package's share picker"
if command -v plasma-apply-colorscheme >/dev/null; then
	[[ "$(kreadconfig6 --file "$pkg_home/.config/kdeglobals" --group General --key ColorScheme)" == Kiri ]] ||
		fail "kiri setup didn't apply the package's colour scheme"
fi
kiri_in "$pkg_home" reset --no-reload || fail "kiri reset exited non-zero: $(tail -n1 "$tmp/out.log")"
# The standard folders ~/.local and ~/.local/state stay, as after a per-user uninstall.
left="$(snapshot "$pkg_home" | grep -vE "$settings_left" | grep -vE "$settings_dirs" | grep -vxE '\./\.local/(state/)?')"
[[ "$left" == "$(grep -vE "$settings_left" <<<"$before" | grep -vE "$settings_dirs")" ]] ||
	fail "kiri reset left something behind:
$left"
# Over a per-user install.
move_home="$(new_home packaged-over-user)"
run_in "$move_home" install --allow-dirty || fail "install into move_home exited non-zero"
record="$(grep '^setting' "$move_home/.local/state/kiri-shell/install-manifest" | sort)"
kiri_in "$move_home" setup --no-reload || fail "kiri setup over a per-user install exited non-zero: $(tail -n1 "$tmp/out.log")"
for gone in .local/share/kiri-shell/shell .local/share/kiri-shell/share-picker .config/systemd/user/kiri-shell.service \
	.local/share/themes/Kiri .local/share/icons/Kiri .local/share/color-schemes/Kiri.colors .config/ghostty/themes/Kiri \
	.local/share/themes/KiriDusk .local/share/kiri-shell/scripts; do
	[[ ! -e "$move_home/$gone" ]] || fail "kiri setup left the per-user install's $gone"
done
[[ "$(grep '^setting' "$move_home/.local/state/kiri-shell/install-manifest" | sort)" == "$record" ]] ||
	fail "kiri setup over a per-user install lost the settings record"
kiri_in "$move_home" reset --no-reload || fail "kiri reset after a move exited non-zero: $(tail -n1 "$tmp/out.log")"
[[ ! -e "$move_home/.local/state/kiri-shell/install-manifest" ]] || fail "kiri reset after a move didn't finish"

# Nothing above touched the real settings.
[[ "$(real_state)" == "$real_before" ]] || fail "the real settings files changed during the test"

if ((failures > 0)); then
	echo "test-install: $failures failure(s)" >&2
	exit 1
fi
echo "test-install: all install/uninstall checks passed"
