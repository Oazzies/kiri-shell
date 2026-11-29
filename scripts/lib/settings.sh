# shellcheck shell=bash
# settings.sh: the app appearance settings scripts/install changes so apps look like Kiri in
# every session, Plasma included (the owner's choice for Phase 7), and how each is read,
# written and put back. Source it after common.sh and install.sh, and define act() first
# (it runs a command, or prints it in a dry run).
#
# A setting's state is "=VALUE" (set to VALUE) or "-VALUE" (not set in the user's own file;
# VALUE is what applied instead, from Plasma's global theme defaults or KDE's own, or "").
# The manifest keeps each setting's state from before the first install as
# "setting<TAB>KEY<TAB>STATE". Uninstall puts it back, unless the user has changed the
# setting since, in which case their newer choice stays.

# KDE's own defaults when neither the user nor the Plasma global theme names one.
readonly KDE_DEFAULT_COLOR_SCHEME=BreezeLight
readonly KDE_DEFAULT_ICON_THEME=breeze
# What kreadconfig6 prints for a key the file doesn't have.
readonly ABSENT="@kiri-absent@"
# The GSettings schema GTK apps read their theme from (through xdg-desktop-portal-gtk in
# Kiri, directly elsewhere).
readonly GNOME_SCHEMA=org.gnome.desktop.interface
readonly PLASMA_CHANGEICONS=/usr/lib/plasma-changeicons
# The GTK theme Kiri's GTK theme imports (package adw-gtk-theme, scripts/gen-themes). A GTK
# theme whose import is missing leaves GTK apps unstyled (transparent windows), so the GTK
# theme is only set while it's there.
readonly ADW_GTK3_DIR=/usr/share/themes/adw-gtk3
readonly ADW_GTK3_DARK_DIR=/usr/share/themes/adw-gtk3-dark
# The colour themes (src/theme/Tokens.qml): Kiri, the design's, and Dusk, its dark twin.
readonly COLOUR_THEMES=(Kiri Dusk)

# Every setting, in the order install applies them (uninstall goes in reverse). Kiri's theme
# name is THEME_NAME (install.sh).
SETTING_KEYS=(
	kde.colorScheme kde.iconTheme
	gtk3.theme gtk3.iconTheme gtk3.preferDark
	gtk4.theme gtk4.iconTheme gtk4.preferDark
	gnome.gtkTheme gnome.iconTheme gnome.colorScheme gnome.accentColor
	ghostty.theme
)

# Prints the app theme name of colour theme $1: THEME_NAME for Kiri, DUSK_THEME_NAME for
# Dusk (install.sh).
theme_name() {
	case "$1" in
	Kiri) printf '%s\n' "$THEME_NAME" ;;
	Dusk) printf '%s\n' "$DUSK_THEME_NAME" ;;
	*) die "unknown colour theme '$1'" ;;
	esac
}

# Prints the state Kiri sets for setting $1 in colour theme $2 (Kiri by default). GNOME
# values are GVariant text, as gsettings prints them. libadwaita apps ignore GTK themes, so
# they get the theme's light or dark scheme and the closest accent libadwaita offers to
# Kiri's ink (slate). Ghostty switches by itself with the system's light or dark setting.
setting_target() {
	local colours="${2:-Kiri}" name dark=false scheme=prefer-light
	name="$(theme_name "$colours")"
	if [[ "$colours" == Dusk ]]; then
		dark=true
		scheme=prefer-dark
	fi
	case "$1" in
	kde.colorScheme | kde.iconTheme | gtk3.theme | gtk3.iconTheme | gtk4.theme | gtk4.iconTheme)
		printf '=%s\n' "$name" ;;
	ghostty.theme) printf '=light:%s,dark:%s\n' "$THEME_NAME" "$DUSK_THEME_NAME" ;;
	gtk3.preferDark | gtk4.preferDark) printf '=%s\n' "$dark" ;;
	gnome.gtkTheme | gnome.iconTheme) printf "='%s'\n" "$name" ;;
	gnome.colorScheme) printf "='%s'\n" "$scheme" ;;
	gnome.accentColor) printf "='slate'\n" ;;
	*) die "unknown setting '$1'" ;;
	esac
}

# Prints the setting whose value shows whether setting $1 is still Kiri's, for a setting
# whose own values aren't Kiri's alone: a light or dark preference, or an accent, which the
# user can choose too. Prints nothing for the others. It's the same toolkit's theme, whose
# names are Kiri's own and which Plasma's GTK sync changes along with the dark preference
# when the user picks a colour scheme there; without adw-gtk3 Kiri doesn't set the theme, so
# then it's the icon theme.
setting_partner() {
	local toolkit
	case "$1" in
	gtk3.preferDark | gtk4.preferDark)
		toolkit="${1%%.*}"
		if setting_ready "$toolkit.theme"; then
			printf '%s.theme\n' "$toolkit"
		else
			printf '%s.iconTheme\n' "$toolkit"
		fi
		;;
	gnome.colorScheme | gnome.accentColor)
		if setting_ready gnome.gtkTheme; then
			printf 'gnome.gtkTheme\n'
		else
			printf 'gnome.iconTheme\n'
		fi
		;;
	esac
}

# Returns 0 if state $2 of setting $1 is one an earlier Kiri set and this one doesn't any
# more: until Phase 9 Ghostty's theme was Kiri alone, before Dusk.
setting_is_old_kiris() {
	[[ "$1" == ghostty.theme && "$2" == "=$THEME_NAME" ]]
}

# Returns 0 if state $2 of setting $1 is what Kiri sets in one of its colour themes, or set
# in an earlier version. A dark preference or an accent counts only while its partner
# setting (setting_partner) is Kiri's too, so one the user chose stays theirs.
setting_is_kiris() {
	local colours partner matched=false
	setting_is_old_kiris "$1" "$2" && return 0
	for colours in "${COLOUR_THEMES[@]}"; do
		[[ "$2" == "$(setting_target "$1" "$colours")" ]] && matched=true && break
	done
	$matched || return 1
	partner="$(setting_partner "$1")"
	[[ -z "$partner" ]] && return 0
	setting_ready "$partner" && setting_is_kiris "$partner" "$(setting_read "$partner")"
}

# Returns 0 if $1 is a setting Kiri manages.
is_setting() {
	is_one_of "$1" "${SETTING_KEYS[@]}"
}

# Exits unless $2 is a state the manifest may hold for setting $1: a known key and a value
# with no tab or newline.
assert_setting() {
	is_setting "$1" || die "manifest names setting '$1', which Kiri doesn't change; refusing to touch it"
	[[ "$2" =~ ^[=-][^$'\t\n']*$ ]] || die "manifest holds an unreadable state for setting '$1'"
}

# Prints the file, group and key behind an ini-style setting $1.
ini_location() {
	case "$1" in
	gtk3.theme) printf '%s\n' "$CONFIG_HOME/gtk-3.0/settings.ini" Settings gtk-theme-name ;;
	gtk3.iconTheme) printf '%s\n' "$CONFIG_HOME/gtk-3.0/settings.ini" Settings gtk-icon-theme-name ;;
	gtk3.preferDark) printf '%s\n' "$CONFIG_HOME/gtk-3.0/settings.ini" Settings gtk-application-prefer-dark-theme ;;
	gtk4.theme) printf '%s\n' "$CONFIG_HOME/gtk-4.0/settings.ini" Settings gtk-theme-name ;;
	gtk4.iconTheme) printf '%s\n' "$CONFIG_HOME/gtk-4.0/settings.ini" Settings gtk-icon-theme-name ;;
	gtk4.preferDark) printf '%s\n' "$CONFIG_HOME/gtk-4.0/settings.ini" Settings gtk-application-prefer-dark-theme ;;
	kde.colorScheme) printf '%s\n' "$CONFIG_HOME/kdeglobals" General ColorScheme ;;
	kde.iconTheme) printf '%s\n' "$CONFIG_HOME/kdeglobals" Icons Theme ;;
	esac
}

# Prints the GSettings key behind setting $1.
gnome_key() {
	case "$1" in
	gnome.gtkTheme) echo gtk-theme ;;
	gnome.iconTheme) echo icon-theme ;;
	gnome.colorScheme) echo color-scheme ;;
	gnome.accentColor) echo accent-color ;;
	esac
}

# Prints the Ghostty config file that sets the theme: the first of Ghostty's two default
# files with a theme line, in the order that wins (Ghostty 1.4 loads config.ghostty after
# config), else config.ghostty (Ghostty's default name).
ghostty_file() {
	local f
	for f in "$CONFIG_HOME/ghostty/config.ghostty" "$CONFIG_HOME/ghostty/config"; do
		if [[ -f "$f" ]] && grep -qE '^[[:space:]]*theme[[:space:]]*=' "$f"; then
			printf '%s\n' "$f"
			return
		fi
	done
	printf '%s\n' "$CONFIG_HOME/ghostty/config.ghostty"
}

# Returns 0 if install may set setting $1 to Kiri's value: its tools are there, and for the
# GTK theme, so is the theme it builds on.
setting_ready() {
	case "$1" in
	gtk3.theme | gtk4.theme | gnome.gtkTheme)
		local dir
		for dir in "$ADW_GTK3_DIR" "$ADW_GTK3_DARK_DIR"; do
			[[ -f "$dir/gtk-3.0/gtk.css" && -f "$dir/gtk-4.0/gtk.css" ]] || return 1
		done
		;;
	esac
	setting_available "$1"
}

# Returns 0 if the tools setting $1 needs are installed (and, for GNOME, the key exists).
setting_available() {
	case "$1" in
	kde.colorScheme) command -v plasma-apply-colorscheme >/dev/null && command -v kreadconfig6 >/dev/null ;;
	kde.iconTheme) [[ -x "$PLASMA_CHANGEICONS" ]] && command -v kreadconfig6 >/dev/null ;;
	gtk*) command -v kreadconfig6 >/dev/null && command -v kwriteconfig6 >/dev/null ;;
	gnome.*) command -v gsettings >/dev/null && gsettings range "$GNOME_SCHEMA" "$(gnome_key "$1")" >/dev/null 2>&1 ;;
	ghostty.theme) command -v ghostty >/dev/null ;;
	*) return 1 ;;
	esac
}

# Prints setting $1's current state.
setting_read() {
	local key="$1" file group name value default
	case "$key" in
	kde.* | gtk*)
		{ read -r file && read -r group && read -r name; } < <(ini_location "$key")
		value="$(kreadconfig6 --file "$file" --group "$group" --key "$name" --default "$ABSENT")"
		if [[ "$value" != "$ABSENT" ]]; then
			printf '=%s\n' "$value"
			return
		fi
		value=""
		if [[ "$key" == kde.* ]]; then
			# What applies instead: Plasma's global theme defaults (~/.config/kdedefaults, which
			# Plasma adds to XDG_CONFIG_DIRS in its own session), else KDE's own.
			value="$(XDG_CONFIG_DIRS="$CONFIG_HOME/kdedefaults:${XDG_CONFIG_DIRS:-/etc/xdg}" \
				kreadconfig6 --file kdeglobals --group "$group" --key "$name")"
			default="$KDE_DEFAULT_COLOR_SCHEME"
			[[ "$key" == kde.iconTheme ]] && default="$KDE_DEFAULT_ICON_THEME"
			value="${value:-$default}"
		fi
		printf -- '-%s\n' "$value"
		;;
	gnome.*) printf '=%s\n' "$(gsettings get "$GNOME_SCHEMA" "$(gnome_key "$key")")" ;;
	ghostty.theme)
		file="$(ghostty_file)"
		value="$( [[ -f "$file" ]] && sed -nE 's/^[[:space:]]*theme[[:space:]]*=[[:space:]]*(.*[^[:space:]])?[[:space:]]*$/\1/p' "$file" | tail -n1)"
		if [[ -f "$file" ]] && grep -qE '^[[:space:]]*theme[[:space:]]*=' "$file"; then
			printf '=%s\n' "$value"
		else
			printf -- '-\n'
		fi
		;;
	*) die "unknown setting '$key'" ;;
	esac
}

# Sets setting $1 to state $2. A "-" state removes the user's own value; for the KDE
# settings it first applies the value that will show through again, because Plasma's tools
# won't apply a scheme they think is already current. Returns 1 if a tool failed or the
# setting doesn't read back as asked (gsettings, for one, exits 0 when it can't reach dconf).
setting_write() {
	local key="$1" state="$2" value="${2:1}" file group name
	case "$key" in
	kde.colorScheme)
		act plasma-apply-colorscheme "$value" || return 1
		if [[ "$state" == -* ]]; then
			act kwriteconfig6 --file "$CONFIG_HOME/kdeglobals" --group General --key ColorScheme --delete || return 1
		fi
		;;
	kde.iconTheme)
		act "$PLASMA_CHANGEICONS" "$value" || return 1
		if [[ "$state" == -* ]]; then
			act kwriteconfig6 --file "$CONFIG_HOME/kdeglobals" --group Icons --key Theme --delete || return 1
		fi
		;;
	gtk*)
		{ read -r file && read -r group && read -r name; } < <(ini_location "$key")
		if [[ "$state" == =* ]]; then
			act mkdir -p "$(dirname "$file")" || return 1
			act kwriteconfig6 --file "$file" --group "$group" --key "$name" "$value" || return 1
		else
			act kwriteconfig6 --file "$file" --group "$group" --key "$name" --delete || return 1
		fi
		;;
	gnome.*) act gsettings set "$GNOME_SCHEMA" "$(gnome_key "$key")" "$value" || return 1 ;;
	ghostty.theme) ghostty_write "$state" || return 1 ;;
	*) die "unknown setting '$key'" ;;
	esac
	"${dry_run:-false}" && return 0
	# "-" states only promise the user's own value is gone; what shows through may differ.
	local now
	now="$(setting_read "$key")" || return 1
	if [[ "$state" == =* ]]; then
		[[ "$now" == "$state" ]]
	else
		[[ "$now" == -* ]]
	fi
}

# Sets Ghostty's theme line to state $1: replaces the last theme line (or adds one), or for
# "-" removes theme lines. Every other line of the user's config stays as it is.
ghostty_write() {
	local state="$1" file
	file="$(ghostty_file)"
	if "${dry_run:-false}"; then
		printf 'would: set the theme line in %s to "%s"\n' "$file" "$state"
		return
	fi
	if grep -qsE '^[[:space:]]*config-file[[:space:]]*=' "$CONFIG_HOME/ghostty/config" "$CONFIG_HOME/ghostty/config.ghostty"; then
		warn "Ghostty's config includes other files; a theme set in one of them wins over $file"
	fi
	mkdir -p "$(dirname "$file")"
	[[ -f "$file" ]] || : >"$file"
	STATE="$state" awk '
		BEGIN { state = ENVIRON["STATE"]; value = substr(state, 2) }
		{ lines[NR] = $0; if ($0 ~ /^[[:space:]]*theme[[:space:]]*=/) last = NR }
		END {
			for (i = 1; i <= NR; i++) {
				if (i == last && substr(state, 1, 1) == "=") print "theme = " value
				else if (!(lines[i] ~ /^[[:space:]]*theme[[:space:]]*=/ && substr(state, 1, 1) == "-")) print lines[i]
			}
			if (!last && substr(state, 1, 1) == "=") print "theme = " value
		}' "$file" >"$file.kiri-tmp"
	cat "$file.kiri-tmp" >"$file"
	rm -f "$file.kiri-tmp"
}
