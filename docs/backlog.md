# Backlog

These are notes for work that is known but not yet scheduled. Any `TODO` in the code must
point to an entry here, by its ID.

| ID | Note | Phase |
|---|---|---|
| B-001 | The design export doesn't include its runtime (`support.js`), so pages don't open in a browser. Ask for a full export if visual review in a browser is needed. | any |
| B-002 | The Dusk and Auto themes (Controls → Theme) aren't designed. | later |
| B-003 | Quickshell's Polkit module could replace `polkit-kde-agent` with an agent in the design's style. It needs an ADR. | later |
| B-004 | Test HDR on labwc's Vulkan renderer on NVIDIA (DP-2 is HDR capable). | after 1 |
| B-006 | Editing a `.js` file doesn't trigger Quickshell's hot reload; editing any `.qml` file does. Cause: in v0.3.2 `QmlScanner` skips non-directory imports before its `.js` branch (`src/core/scan.cpp`), so JS files are neither watched nor linked into the tooling tree. Workaround: save a `.qml` file after editing JS. Not yet reported upstream. | any |
| B-007 | The pre-commit hook runs `scripts/check` on the working tree, not on the staged snapshot, so unstaged fixes can mask a broken commit. Consider checking a `git stash --keep-index` snapshot. | later |
| B-010 | Screen sharing picks its output through a zenity list (`portals/xdpw-labwc.conf`), a GTK dialog that doesn't match the design. Replace it with a Greige picker: xdg-desktop-portal-wlr's `dmenu` chooser reads one output name from a command's stdout, so it can call the shell over `qs ipc`. | 4 |
| B-011 | Apps now start through `uwsm app -t service` in the real session (Phase 2: the dock, and labwc's Super+E), but that path has only been checked by tests, never in a real session. On the first real-session test, confirm that an app started from the dock gets its own `app-*.service` unit (`systemctl --user list-units 'app-*'`), survives `systemctl --user restart greige-shell`, and starts without a noticeable delay. | 5 |
| B-012 | Releasing Super after Super+scroll, Super+middle click, or Super+click on the desktop or bar opens the launcher, because labwc only cancels a pending release bind when a key or another binding runs (`discovery.md` §7). Options once the launcher exists: catch-all Super mouse bindings in labwc, or ask upstream to cancel release binds on any pointer button or scroll. | 5 |
