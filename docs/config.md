# Configuration

User settings live in `$XDG_CONFIG_HOME/kiri-shell/config.json`, which by default is
`~/.config/kiri-shell/config.json` (see [ADR 0004](adr/0004-config-and-state-locations.md)).

- **The file is optional.** The shell runs with defaults when it's missing.
- **The shell never writes this file.**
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

## Schema, version 1

```json
{
  "version": 1,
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
  "dock": {
    "pinned": [
      { "app": "systemsettings", "icon": "settings" },
      { "app": "org.kde.plasma-systemmonitor", "icon": "monitor" },
      { "app": "org.pulseaudio.pavucontrol", "icon": "mixer" },
      { "app": "steam", "icon": "games" },
      { "app": "org.kde.dolphin", "icon": "files" },
      { "app": "com.mitchellh.ghostty", "icon": "terminal" },
      { "app": "org.kde.kwrite", "icon": "notes" },
      { "app": "firefox", "icon": "browser" },
      { "app": "org.kde.kate", "icon": "code" },
      { "app": "youtube-music-desktop-app", "icon": "music" },
      { "app": "org.kde.spectacle", "icon": "screenshot" }
    ]
  }
}
```

| Key | Type | Default | Meaning |
|---|---|---|---|
| `version` | whole number ≥ 1 | `1` | The schema version of the file. A missing version is read as the current one, with a warning. |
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
| `dock.pinned` | list of `{ "app", "icon" }` | the 11 apps above | The apps pinned to the dock, top to bottom. Apps with open windows that aren't pinned follow them. |

Each `dock.pinned` entry:

- **`app`** is a desktop entry ID: the file name of the app's `.desktop` file without
  `.desktop`, such as `firefox` or `org.kde.kate`. A trailing `.desktop` is accepted. The
  files live in `/usr/share/applications` and `~/.local/share/applications`.
- **`icon`** is optional: the name of one of Kiri's own icons. The app icons are
  `settings`, `monitor`, `mixer`, `games`, `files`, `terminal`, `notes`, `browser`, `code`,
  `music`, `screenshot`, `night` and `app`. Any other name in `src/theme/IconData.js` is
  accepted too, but those are the bar's small glyphs. Left out, the dock shows the app's icon
  from the installed icon theme.
- An entry that isn't valid, or that repeats an app already pinned, is logged with its
  position (such as `dock.pinned[2]`) and skipped; the rest of the list is kept. A value that
  isn't a list at all is logged and replaced by the default list. `[]` pins nothing.
- A pinned app that isn't installed is hidden from the dock and logged once.
- The ID is matched the way the desktop entry lookup matches it, which ignores case, so
  `alacritty` pins `Alacritty`. Two spellings of one app pin it once.

The night light itself is switched on and off from quick settings or the dock, and the shell
remembers that switch in its own state file, not here (see
[ADR 0004](adr/0004-config-and-state-locations.md)). The keys above only set its schedule.
Changes apply live: a running night light restarts with the new schedule.

A key the schema doesn't know is logged and ignored, so typos show up in the log.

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
