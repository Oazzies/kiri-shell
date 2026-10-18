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
| B-008 | A config file created in a `~/.config/greige/` folder that didn't exist at start-up isn't picked up until restart, because Quickshell's FileView can't watch a missing folder. Fix: the install script (Phase 1) creates the empty folder. | 1 |
| B-010 | Screen sharing picks its output through a zenity list (`portals/xdpw-labwc.conf`), a GTK dialog that doesn't match the design. Replace it with a Greige picker: xdg-desktop-portal-wlr's `dmenu` chooser reads one output name from a command's stdout, so it can call the shell over `qs ipc`. | 4 |
