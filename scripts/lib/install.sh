# shellcheck shell=bash
# install.sh: install locations and the manifest format shared by scripts/install and
# scripts/uninstall (ADR 0004). Source it after common.sh.
#
# The manifest lists everything an install wrote, one tab-separated record per line:
#   file<TAB>PATH             a file Greige installed
#   dir<TAB>PATH              a directory Greige owns entirely (the shell, the theme)
#   backup<TAB>PATH<TAB>COPY  a file that existed before the install, moved to COPY
#   created<TAB>PATH          a directory the install created; uninstall removes it if empty
# The install writes the manifest before it changes anything, listing what it's about to do,
# so an interrupted install can still be undone or finished.

# Sets CONFIG_HOME, DATA_HOME, STATE_HOME, SHELL_DIR, SHARE_PICKER, THEME_DIR, MANIFEST,
# INSTALL_FILES and INSTALL_PARENTS from HOME and the XDG base directory variables.
# The variables it sets are read by the scripts that source this file, which shellcheck
# can't see when it checks this file on its own.
# shellcheck disable=SC2034
resolve_install_paths() {
	[[ -n "${HOME:-}" && "$HOME" == /* ]] || die "HOME must be an absolute path"
	CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
	DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
	STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
	# kiri-shell.service starts the shell from %h/.local/share/kiri-shell/shell.
	[[ "$DATA_HOME" == "$HOME/.local/share" ]] ||
		die "XDG_DATA_HOME='$DATA_HOME' isn't supported: kiri-shell.service expects the shell in ~/.local/share/kiri-shell/shell"
	SHELL_DIR="$DATA_HOME/kiri-shell/shell"
	SHARE_PICKER="$DATA_HOME/kiri-shell/share-picker"
	THEME_DIR="$DATA_HOME/themes/Greige"
	MANIFEST="$STATE_HOME/kiri-shell/install-manifest"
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
		"$DATA_HOME/kiri-shell/share-picker"
	)
	# Directories an install may create, deepest first so uninstall can remove them in order.
	INSTALL_PARENTS=(
		"$CONFIG_HOME/systemd/user"
		"$CONFIG_HOME/systemd"
		"$CONFIG_HOME/labwc"
		"$CONFIG_HOME/xdg-desktop-portal"
		"$CONFIG_HOME/xdg-desktop-portal-wlr"
		"$CONFIG_HOME/kiri-shell"
		"$DATA_HOME/kiri-shell"
		"$DATA_HOME/themes"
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
# a known install file, its backup copy, one of the two directories Greige owns, or one of
# the parent directories. Guards every removal against a damaged manifest.
assert_managed_path() {
	local kind="$1" path="$2"
	case "$kind" in
	file) is_one_of "$path" "${INSTALL_FILES[@]}" ||
		die "manifest names file '$path', which Greige doesn't install; refusing to touch it" ;;
	copy) is_one_of "${path%.kiri-backup}" "${INSTALL_FILES[@]}" && [[ "$path" == *.kiri-backup ]] ||
		die "manifest names backup '$path', which isn't a Greige backup; refusing to touch it" ;;
	dir) [[ "$path" == "$SHELL_DIR" || "$path" == "$THEME_DIR" ]] ||
		die "manifest names directory '$path', which Greige doesn't own; refusing to touch it" ;;
	created) is_one_of "$path" "${INSTALL_PARENTS[@]}" ||
		die "manifest names directory '$path', which Greige doesn't create; refusing to touch it" ;;
	*) die "unknown manifest record '$kind'" ;;
	esac
}

# Returns 0 if $1 exists, or is a symlink (even a dangling one).
present() {
	[[ -e "$1" || -L "$1" ]]
}

# Reads the manifest (if any) into PREV_FILES, PREV_DIRS, PREV_CREATED and PREV_BACKUPS
# (path -> copy), checking every path first.
# The variables it sets are read by the scripts that source this file, which shellcheck
# can't see when it checks this file on its own.
# shellcheck disable=SC2034
read_manifest() {
	declare -gA PREV_FILES=() PREV_DIRS=() PREV_CREATED=() PREV_BACKUPS=()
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
		"") ;;
		*) die "unreadable manifest line in $MANIFEST: '$kind'" ;;
		esac
	done <"$MANIFEST"
}

# Writes a manifest from the associative arrays named by $1 (files), $2 (dirs), $3 (backups:
# path -> copy) and $4 (created dirs), replacing the old one in a single rename.
write_manifest() {
	local -n w_files="$1" w_dirs="$2" w_backups="$3" w_created="$4"
	local path
	mkdir -p "$(dirname "$MANIFEST")"
	{
		for path in "${!w_files[@]}"; do printf 'file\t%s\n' "$path"; done
		for path in "${!w_dirs[@]}"; do printf 'dir\t%s\n' "$path"; done
		for path in "${!w_backups[@]}"; do printf 'backup\t%s\t%s\n' "$path" "${w_backups[$path]}"; done
		for path in "${!w_created[@]}"; do printf 'created\t%s\n' "$path"; done
	} | sort >"$MANIFEST.tmp"
	mv -f "$MANIFEST.tmp" "$MANIFEST"
}
