# Configuration

User settings live in `$XDG_CONFIG_HOME/greige/config.json`, which by default is
`~/.config/greige/config.json` (see [ADR 0004](adr/0004-config-and-state-locations.md)).

- **The file is optional.** The shell runs with defaults when it's missing.
- **The shell never writes this file.**
- **Changes apply live.** The file is watched and reloaded on save.
- **Bad values never stop the shell.** An invalid value is logged with its key and the
  reason, then replaced by its default. A file that isn't valid JSON is logged, and the
  defaults are used.
- **The `version` field says which schema the file follows.** Older versions are migrated in
  memory on load. A newer version than the shell knows is read as best it can: known keys are
  used, and the rest are logged and ignored.
- **`GREIGE_CONFIG_FILE`** overrides the path. Development uses it.

The schema is filled in with the config loader (Phase 0, step 7).
