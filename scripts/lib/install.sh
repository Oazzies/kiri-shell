# shellcheck shell=bash
# install.sh: install locations and the manifest format shared by scripts/install and
# scripts/uninstall (ADR 0004). Source it after common.sh.
#
# The manifest lists everything an install wrote, one tab-separated record per line:
#   file<TAB>PATH             a file Greige installed
#   dir<TAB>PATH              a directory Greige owns entirely (the shell, the theme)
#   backup<TAB>PATH<TAB>COPY  a file that existed before the install, moved to COPY

# Sets CONFIG_HOME, DATA_HOME, STATE_HOME, SHELL_DIR, THEME_DIR and MANIFEST from HOME and the
# XDG base directory variables.
# The variables it sets are read by the scripts that source this file, which shellcheck
# can't see when it checks this file on its own.
# shellcheck disable=SC2034
resolve_install_paths() {
	[[ -n "${HOME:-}" && "$HOME" == /* ]] || die "HOME must be an absolute path"
	CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
	DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
	STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
	# greige-shell.service starts the shell from %h/.local/share/greige/shell.
	[[ "$DATA_HOME" == "$HOME/.local/share" ]] ||
		die "XDG_DATA_HOME='$DATA_HOME' isn't supported: greige-shell.service expects the shell in ~/.local/share/greige/shell"
	SHELL_DIR="$DATA_HOME/greige/shell"
	THEME_DIR="$DATA_HOME/themes/Greige"
	MANIFEST="$STATE_HOME/greige/install-manifest"
}

# Exits unless $1 is a path an install may write or remove: a file under HOME, or exactly
# one of the two directories Greige owns. Guards every removal against a damaged manifest.
assert_managed_path() {
	local kind="$1" path="$2"
	case "$kind" in
	dir) [[ "$path" == "$SHELL_DIR" || "$path" == "$THEME_DIR" ]] ||
		die "manifest names directory '$path', which Greige doesn't own; refusing to touch it" ;;
	file) [[ "$path" == "$HOME"/?* && "$path" != *"/../"* ]] ||
		die "manifest names file '$path' outside HOME; refusing to touch it" ;;
	*) die "unknown manifest record '$kind'" ;;
	esac
}

# Reads the manifest (if any) into PREV_FILES, PREV_DIRS and PREV_BACKUPS (path -> copy).
# The variables it sets are read by the scripts that source this file, which shellcheck
# can't see when it checks this file on its own.
# shellcheck disable=SC2034
read_manifest() {
	declare -gA PREV_FILES=() PREV_DIRS=() PREV_BACKUPS=()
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
		backup)
			assert_managed_path file "$path"
			assert_managed_path file "$copy"
			PREV_BACKUPS["$path"]="$copy"
			;;
		"") ;;
		*) die "unreadable manifest line in $MANIFEST: '$kind'" ;;
		esac
	done <"$MANIFEST"
}
