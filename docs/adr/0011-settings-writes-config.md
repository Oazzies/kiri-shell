# ADR 0011: the Settings window writes the config file

- Status: accepted (Phase 11b, the owner's request of 2026-12-08 for a Settings window,
  built while the owner was away and asked for no approvals in between, 2026-12-09)
- Date: 2026-12-09
- Amends: ADR 0004 ("the shell only reads it")

## Context

ADR 0004 made `~/.config/kiri-shell/config.json` the user's file: the shell reads it, never
writes it, and "a settings UI would be a separate, explicit decision". The owner asked for a
Kiri Settings window for what the config file and quick settings hold (Phase 11b), so the
shell has to write the file.

What a writer must not do:

- lose what the user wrote: keys Settings doesn't show (`icons.apps`, `updates.command`), and
  values Settings can't express;
- break a file the user is in the middle of editing, or one that doesn't parse;
- race the user's editor into a half-written file;
- move user choices into the state file, where the user can't see or edit them.

## Decision

- The shell writes `config.json` only from the Settings window, one key per change, when
  the user changes that setting. Nothing else in the shell writes it.
- A change reads the file's current text, sets the one key in the parsed JSON object (making
  the objects on its path if needed), sets `version` to the current schema version if it's
  missing, and writes the whole object back, two-space indented, atomically (a temporary
  file renamed over the old one, Quickshell's `FileView.atomicWrites`). Every other key, and
  its value, stays as it was, valid or not; only formatting (indentation, key order within
  an object kept) is normalised. The logic is pure JavaScript (`config/ConfigEdit.js`) with
  unit tests.
- A file that isn't a JSON object (a syntax error, a list, an empty file with only spaces) is
  never written over: the change is refused with a toast saying the file has an error, and
  where. A missing file is created, with `version` and the one key.
- The shell's watcher reads the written file back as it reads the user's edits, so a change
  from Settings and an edit by hand go the same way: validated, applied live, logged.
- "Reset to default" removes the key instead of writing the default's value, so a later
  change of default reaches the user.
- Quick settings' switches stay in the state file, as now (Do Not Disturb, the night light's
  switch, Dusk, the icon style override): they're the current state, not preferences. The
  Settings window shows the same switches and changes them the same way.

## Consequences

- The user can still edit the file by hand at any time; the next Settings change starts from
  whatever is in it then.
- An edit in an editor that has the file open and unsaved can be overwritten by that
  editor's next save, as with any two writers; the shell's own write is never half-done.
- Comments aren't possible in JSON, so none are lost. Key order within an object is kept;
  a key Settings adds goes at the end of its object.
- `docs/config.md` says the Settings window writes the file, and how.
