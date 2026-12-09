# shellcheck shell=bash
# install.sh: install locations and the manifest format shared by scripts/install and
# scripts/uninstall (ADR 0004). Source it after common.sh.
#
# The manifest lists everything an install wrote, one tab-separated record per line:
#   file<TAB>PATH             a file Kiri installed
#   dir<TAB>PATH              a directory Kiri owns entirely (the shell, the theme)
#   backup<TAB>PATH<TAB>COPY  a file that existed before the install, moved to COPY
#   created<TAB>PATH          a directory the install created; uninstall removes it if empty
#   setting<TAB>KEY<TAB>STATE an app setting the install changed, and its state before
#                             (scripts/lib/settings.sh)
# The install writes the manifest before it changes anything, listing what it's about to do,
# so an interrupted install can still be undone or finished.

# Sets CONFIG_HOME, DATA_HOME, STATE_HOME, SHELL_DIR, SHARE_PICKER, THEME_NAME, THEME_DIR,
# ICON_DIR, their DUSK_ twins, SCRIPTS_DIR, MANIFEST, ICON_CACHE, INSTALL_FILES and
# INSTALL_PARENTS from HOME and the XDG base directory variables.
# The variables it sets are read by the scripts that source this file, which shellcheck
# can't see when it checks this file on its own.
# shellcheck disable=SC2034
resolve_install_paths() {
	[[ -n "${HOME:-}" && "$HOME" == /* ]] || die "HOME must be an absolute path"
	CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
	DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
	STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
	SHELL_DIR="$DATA_HOME/kiri-shell/shell"
	SHARE_PICKER="$DATA_HOME/kiri-shell/share-picker"
	THEME_NAME=Kiri
	# The same themes in the Dusk colours (scripts/gen-themes, scripts/gen-labwc).
	DUSK_THEME_NAME=KiriDusk
	# The window theme (labwc) and the GTK themes share one theme folder, as GTK and labwc
	# both look for themes by name in ~/.local/share/themes.
	THEME_DIR="$DATA_HOME/themes/$THEME_NAME"
	ICON_DIR="$DATA_HOME/icons/$THEME_NAME"
	DUSK_THEME_DIR="$DATA_HOME/themes/$DUSK_THEME_NAME"
	DUSK_ICON_DIR="$DATA_HOME/icons/$DUSK_THEME_NAME"
	# kiri-appearance (run by the shell to switch the apps' theme), kiri-displays (the
	# display layout) and the libraries they use.
	SCRIPTS_DIR="$DATA_HOME/kiri-shell/scripts"
	MANIFEST="$STATE_HOME/kiri-shell/install-manifest"
	# Where the shell keeps app icons converted by kiri-icons (src/services/AppIcons.qml,
	# which also ignores a relative XDG_CACHE_HOME). Written at run time, not installed.
	local cache_home="${XDG_CACHE_HOME:-}"
	[[ "$cache_home" == /* ]] || cache_home="$HOME/.cache"
	ICON_CACHE="$cache_home/kiri-shell/icons"
	# Every file an install has ever written. The manifest may name only these, so a damaged
	# manifest can't make uninstall delete anything else. A file a later version stops
	# shipping stays in this list, so the next install can still remove it.
	INSTALL_FILES=(
		"$CONFIG_HOME/labwc/rc.xml"
		"$CONFIG_HOME/labwc/autostart"
		"$CONFIG_HOME/labwc/shutdown"
		"$CONFIG_HOME/labwc/environment"
		"$CONFIG_HOME/xdg-desktop-portal/labwc-portals.conf"
		"$CONFIG_HOME/xdg-desktop-portal-wlr/labwc"
		"$CONFIG_HOME/systemd/user/kiri-session.target"
		"$CONFIG_HOME/systemd/user/kiri-shell.service"
		"$CONFIG_HOME/systemd/user/kiri-displays.service"
		"$DATA_HOME/applications/kiri-display-layout.desktop"
		"$DATA_HOME/applications/kiri-settings.desktop"
		"$DATA_HOME/kiri-shell/share-picker"
		"$DATA_HOME/color-schemes/$THEME_NAME.colors"
		"$CONFIG_HOME/ghostty/themes/$THEME_NAME"
		"$DATA_HOME/color-schemes/$DUSK_THEME_NAME.colors"
		"$CONFIG_HOME/ghostty/themes/$DUSK_THEME_NAME"
	)
	# Directories an install may create, deepest first so uninstall can remove them in order.
	INSTALL_PARENTS=(
		"$CONFIG_HOME/systemd/user"
		"$CONFIG_HOME/systemd"
		"$CONFIG_HOME/labwc"
		"$CONFIG_HOME/xdg-desktop-portal"
		"$CONFIG_HOME/xdg-desktop-portal-wlr"
		"$CONFIG_HOME/kiri-shell"
		"$CONFIG_HOME/ghostty/themes"
		"$CONFIG_HOME/ghostty"
		"$DATA_HOME/kiri-shell"
		"$DATA_HOME/applications"
		"$DATA_HOME/themes"
		"$DATA_HOME/icons"
		"$DATA_HOME/color-schemes"
		"$STATE_HOME/kiri-shell"
	)
}

# Returns 0 if $1 equals one of the remaining arguments.
is_one_of() {
	local needle="$1" item
	shift
	for item in "$@"; do
		[[ "$item" == "$needle" ]] && return 0
	done
	return 1
}

# Exits unless $2 is a path the install may write or remove as a record of kind $1:
# a known install file, its backup copy, one of the three directories Kiri owns, or one of
# the parent directories. Guards every removal against a damaged manifest.
assert_managed_path() {
	local kind="$1" path="$2"
	case "$kind" in
	file) is_one_of "$path" "${INSTALL_FILES[@]}" ||
		die "manifest names file '$path', which Kiri doesn't install; refusing to touch it" ;;
	copy) is_one_of "${path%.kiri-backup}" "${INSTALL_FILES[@]}" && [[ "$path" == *.kiri-backup ]] ||
		die "manifest names backup '$path', which isn't a Kiri backup; refusing to touch it" ;;
	dir) is_one_of "$path" "$SHELL_DIR" "$THEME_DIR" "$ICON_DIR" "$DUSK_THEME_DIR" "$DUSK_ICON_DIR" "$SCRIPTS_DIR" ||
		die "manifest names directory '$path', which Kiri doesn't own; refusing to touch it" ;;
	created) is_one_of "$path" "${INSTALL_PARENTS[@]}" ||
		die "manifest names directory '$path', which Kiri doesn't create; refusing to touch it" ;;
	*) die "unknown manifest record '$kind'" ;;
	esac
}

# Returns 0 if $1 exists, or is a symlink (even a dangling one).
present() {
	[[ -e "$1" || -L "$1" ]]
}

# Reads the manifest (if any) into PREV_FILES, PREV_DIRS, PREV_CREATED, PREV_BACKUPS
# (path -> copy) and PREV_SETTINGS (key -> state before the install), checking every record
# first. Needs settings.sh.
# The variables it sets are read by the scripts that source this file, which shellcheck
# can't see when it checks this file on its own.
# shellcheck disable=SC2034
read_manifest() {
	declare -gA PREV_FILES=() PREV_DIRS=() PREV_CREATED=() PREV_BACKUPS=() PREV_SETTINGS=()
	[[ -f "$MANIFEST" ]] || return 0
	local kind path copy
	while IFS=$'\t' read -r kind path copy; do
		case "$kind" in
		file)
			assert_managed_path file "$path"
			PREV_FILES["$path"]=1
			;;
		dir)
			assert_managed_path dir "$path"
			PREV_DIRS["$path"]=1
			;;
		created)
			assert_managed_path created "$path"
			PREV_CREATED["$path"]=1
			;;
		backup)
			assert_managed_path file "$path"
			assert_managed_path copy "$copy"
			PREV_BACKUPS["$path"]="$copy"
			;;
		setting)
			assert_setting "$path" "$copy"
			PREV_SETTINGS["$path"]="$copy"
			;;
		"") ;;
		*) die "unreadable manifest line in $MANIFEST: '$kind'" ;;
		esac
	done <"$MANIFEST"
}

# Writes a manifest from the associative arrays named by $1 (files), $2 (dirs), $3 (backups:
# path -> copy), $4 (created dirs) and $5 (settings: key -> state before), replacing the old
# one in a single rename.
write_manifest() {
	local -n w_files="$1" w_dirs="$2" w_backups="$3" w_created="$4" w_settings="$5"
	local path
	mkdir -p "$(dirname "$MANIFEST")"
	{
		for path in "${!w_files[@]}"; do printf 'file\t%s\n' "$path"; done
		for path in "${!w_dirs[@]}"; do printf 'dir\t%s\n' "$path"; done
		for path in "${!w_backups[@]}"; do printf 'backup\t%s\t%s\n' "$path" "${w_backups[$path]}"; done
		for path in "${!w_created[@]}"; do printf 'created\t%s\n' "$path"; done
		for path in "${!w_settings[@]}"; do printf 'setting\t%s\t%s\n' "$path" "${w_settings[$path]}"; done
	} | sort >"$MANIFEST.tmp"
	mv -f "$MANIFEST.tmp" "$MANIFEST"
}
