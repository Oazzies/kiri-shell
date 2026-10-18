# Configuration

User settings live in `$XDG_CONFIG_HOME/greige/config.json`, which by default is
`~/.config/greige/config.json` (see [ADR 0004](adr/0004-config-and-state-locations.md)).

- **The file is optional.** The shell runs with defaults when it's missing.
- **The shell never writes this file.**
- **Changes apply live.** The file is watched and reloaded when it's saved, replaced,
  deleted or created. There's one exception: if the `greige/` folder itself doesn't exist
  when the shell starts, creating it and the file later isn't noticed until the shell
  restarts, because Quickshell can't watch a missing folder. `scripts/install` creates the
  empty folder, so this only affects a folder deleted after the install.
- **Bad values never stop the shell.** An invalid value is logged with its key and the
  reason, then replaced by its default. A file that isn't valid JSON is logged, and the
  defaults are used.
- **The `version` field says which schema the file follows.** Older versions are migrated in
  memory on load. A newer version than the shell knows is read as best it can: known keys are
  used, and the rest are logged and ignored.
- **`GREIGE_CONFIG_FILE`** overrides the path. Development uses it.

## Schema, version 1

```json
{
  "version": 1,
  "desktop": {
    "sun": {
      "visible": true,
      "color": null
    }
  }
}
```

| Key | Type | Default | Meaning |
|---|---|---|---|
| `version` | whole number ≥ 1 | `1` | The schema version of the file. A missing version is read as the current one, with a warning. |
| `desktop.sun.visible` | `true` / `false` | `true` | Draws the sun on the wallpaper (used from Phase 3). |
| `desktop.sun.color` | `"#RRGGBB"`, `"#AARRGGBB"` or `null` | `null` | The sun's colour. `null` means the theme's sun red. The design offers `#E2473D`, `#C9783E`, `#3B3934` and `#7B8A6E`. |

A key the schema doesn't know is logged and ignored, so typos show up in the log.

## Where the logic lives

- `src/config/ConfigSchema.js` is pure and unit tested (`tests/qml/tst_ConfigSchema.qml`).
  It holds the defaults, validation and migrations (`MIGRATIONS[n]` turns version *n*
  into *n + 1*).
- `src/services/Config.qml` reads the file and logs under `greige.services.config`.

## Changing the format

1. Bump `CURRENT_VERSION`.
2. Add `MIGRATIONS[old]`.
3. Add tests that load a file in the old format.
4. Document the change here.

Never break reading an older file.
