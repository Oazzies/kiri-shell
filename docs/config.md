# Configuration

User settings live in `$XDG_CONFIG_HOME/kiri-shell/config.json`, which by default is
`~/.config/kiri-shell/config.json` (see [ADR 0004](adr/0004-config-and-state-locations.md)).

- **The file is optional.** The shell runs with defaults when it's missing.
- **The Settings window writes one key at a time** ([ADR 0011](adr/0011-settings-writes-config.md)).
  Everything else in the file stays: other keys, unknown keys, even invalid values. Only the
  formatting is normalised (two-space indentation), and a new key goes at the end of its
  object. "Reset" removes the key, so its default applies. A missing file is made with
  `version` and the one key; an older version is migrated first. A file that isn't a JSON
  object (a syntax error, a list) is never written over: the change is refused, with a
  toast saying so. Nothing else in the shell writes the file. The quick settings switches
  (Do Not Disturb, the night light, Dusk, the icon style) live in the state file, not here.
- **Changes apply live.** The file is watched and reloaded when it's saved, replaced,
  deleted or created. There's one exception: if the `kiri-shell/` folder itself doesn't exist
  when the shell starts, creating it and the file later isn't noticed until the shell
  restarts, because Quickshell can't watch a missing folder. `scripts/install` creates the
  empty folder, so this only affects a folder deleted after the install.
- **Bad values never stop the shell.** An invalid value is logged with its key and the
  reason, then replaced by its default. A file that isn't valid JSON is logged, and the
  defaults are used.
- **The `version` field says which schema the file follows.** Older versions are migrated in
  memory on load. A newer version than the shell knows is read as best it can: known keys are
  used, and the rest are logged and ignored.
- **`KIRI_CONFIG_FILE`** overrides the path. Development uses it.

## Schema, version 2

```json
{
  "version": 2,
  "desktop": {
    "sun": {
      "visible": true,
      "color": null
    }
  },
  "nightLight": {
    "from": "20:00",
    "to": "07:00",
    "temperature": 4000
  },
  "updates": {
    "command": ["ghostty", "-e", "arch-update"],
    "interval": 2
  },
  "clipboard": {
    "maxItems": 100
  },
  "idle": {
    "dimAfter": 300,
    "lockAfter": 600,
    "suspendAfter": 0
  },
  "motion": {
    "reduced": false
  },
  "screens": {
    "main": ""
  },
  "icons": {
    "apps": {}
  },
  "bar": {
    "metrics": ["cpu", "ram", "gpu", "disk"]
  }
}
```

| Key | Type | Default | Meaning |
|---|---|---|---|
| `version` | whole number ≥ 1 | `2` | The schema version of the file. A missing version is read as the current one, with a warning. |
| `desktop.sun.visible` | `true` / `false` | `true` | Draws the sun on the wallpaper. |
| `desktop.sun.color` | `"#RRGGBB"`, `"#AARRGGBB"` or `null` | `null` | The sun's colour. `null` means the theme's sun red. The design offers `#E2473D`, `#C9783E`, `#3B3934` and `#7B8A6E`. |
| `nightLight.from` | `"HH:MM"`, 24-hour | `"20:00"` | When the night light starts turning warm. It eases in over about an hour. |
| `nightLight.to` | `"HH:MM"`, 24-hour | `"07:00"` | When it eases back to daylight colour. Must differ from `from`; if they're the same, both defaults are used. |
| `nightLight.temperature` | whole number, 1000–6000 | `4000` | How warm the night colour is, in kelvin: lower is warmer. Daylight is 6500. |
| `updates.command` | list of words, the program first | `["ghostty", "-e", "arch-update"]` | What the updates card's "Update now" runs: a terminal with an interactive updater, so the password prompt stays in the terminal. The shell never runs `sudo` itself. A list rather than one string, so no quoting is needed. |
| `clipboard.maxItems` | whole number, 10–750 | `100` | How many entries the clipboard history keeps, newest first. It's stored by cliphist in `~/.cache/cliphist/db`, unencrypted, and survives logging out. Entries a password manager marks as sensitive are never stored. "Clear all" in the clipboard popup empties it. |
| `idle.dimAfter` | whole number of seconds, 0–86400 | `300` | How long without input before the screens dim. Any input brightens them again. `0` never dims. |
| `idle.lockAfter` | whole number of seconds, 0–86400 | `600` | How long without input before the screen locks. `0` never locks on idle. None of the idle steps run while a media player plays, a window is fullscreen or an app asks not to idle. |
| `idle.suspendAfter` | whole number of seconds, 0–86400 | `0` | How long without input before the computer suspends (it locks first). `0`, the default, never suspends on idle. |
| `updates.interval` | whole number of hours, 1–24 | `2` | How often the shell checks for updates with `checkupdates`, after a first check shortly after start. |
| `motion.reduced` | `true` / `false` | `false` | Reduced motion: every animation becomes a short fade (120 ms). Popups and notifications fade in place instead of sliding, the toggle knob jumps, and the clock's digits cross-fade instead of rolling. Hover and press colours still fade. Applies live. |
| `screens.main` | string | `""` | The main screen: the only one with the bar, dock, clock and sun, the popups, launcher, OSD and toasts, and the lock screen's password. The other screens show only the wallpaper. A connector name such as `"DP-3"` or a monitor model such as `"DELL U2720Q"` (`wlr-randr` lists both), matched exactly. `""` means the leftmost screen. When the named screen isn't connected, the leftmost one takes over until it's back. Applies live. |
| `bar.metrics` | list of `"cpu"`, `"ram"`, `"gpu"`, `"disk"` | all four | The system metrics the bar shows next to the network traffic, always in that order: CPU and GPU load, memory in use, and the root file system's space in use, in percent. Each at most once; `[]` shows none and reads nothing. A metric whose source is missing (no GPU tool, for one) hides itself. Applies live. |
| `icons.style` | `"kiri"` or `"apps"` | `"kiri"` | App icons in the dock, launcher, notifications and tray: each app's logo in Kiri's style, or the apps' own icons. The quick settings switch overrides it until this key is changed (also while the shell isn't running), which hands the choice back to the config. Applies live. |
| `icons.apps` | map of app ID to text | `{}` | Fixes for app icons the shell converts badly (see below). Applies live. |

### App icons

The dock, launcher, notifications and tray show each app's own logo, drawn in Kiri's style:
one ink shape with the logo cut out ([ADR 0010](adr/0010-app-logos.md)). An icon that can't
be converted shows the app's initials in a shape for its kind. When an app's result looks
wrong, `icons.apps` gives it another source, keyed by its desktop ID (the desktop file's
name, with or without `.desktop`: `firefox`, `org.kde.dolphin`). A tray icon is keyed by the
tray app's own ID instead (the StatusNotifierItem ID the app gives itself), which is often,
but not always, the same:

```json
"icons": {
  "apps": {
    "btop": "letters",
    "jconsole-java17-openjdk": "java",
    "steam": "/home/me/Pictures/steam-logo.svg"
  }
}
```

- `"letters"`: the app's initials, in the shape for its kind.
- an icon name from the icon themes (`java`, `utilities-terminal`): that icon, converted.
- the absolute path of an SVG or PNG file: that file, converted. A simple, flat logo
  converts best.

An entry that's none of these is logged and skipped; the others still apply. Converted
icons are kept in `~/.cache/kiri-shell/icons/`; deleting that folder makes them again, also
while the shell runs. A newer `kiri-icons` makes its icons again by itself.
`scripts/icon-sheet` (in the source tree) draws every installed app's result on one sheet.

The dock's pinned apps aren't set here. They're pinned and unpinned from the dock's
right-click menu ("Pin to dock", "Unpin from dock"), and the shell keeps them in its state
file (`pinnedApps`, at most 30), like the switches below. Nothing is pinned to begin with:
the dock shows the apps that have windows open.

The night light itself is switched on and off from quick settings or the dock, and the shell
remembers that switch in its own state file, not here (see
[ADR 0004](adr/0004-config-and-state-locations.md)). The keys above only set its schedule.
Changes apply live: a running night light restarts with the new schedule.

A key the schema doesn't know is logged and ignored, so typos show up in the log.

## Versions

- **2** (Phase 9): `dock.pinned` is gone. A version 1 file is read as version 2. If it has
  `dock.pinned`, a warning says so (`dock.pinned: no longer read …`) each time the file
  loads, and the rest of the file is read as before. Pin the apps again from the dock's
  menu, then delete the key to quiet the log.
- **1**: the first format.

## Where the logic lives

- `src/config/ConfigSchema.js` is pure and unit tested (`tests/qml/tst_ConfigSchema.qml`).
  It holds the defaults, validation and migrations (`MIGRATIONS[n]` turns version *n*
  into *n + 1*).
- `src/services/Config.qml` reads the file and logs under `kiri.services.config`.

## Changing the format

1. Bump `CURRENT_VERSION`.
2. Add `MIGRATIONS[old]`.
3. Add tests that load a file in the old format.
4. Document the change here.

Never break reading an older file.
