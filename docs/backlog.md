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
| B-013 | The dock's right-click menu is pointer-only: the dock never takes the keyboard, so arrows, Enter and Escape don't reach it. Taking the keyboard exclusively while a menu is open was tried in Phase 2. Qt refuses a grabbing popup that wasn't opened by an input event on the dock, and if that happens the dock would hold the keyboard with no menu showing. Revisit with a virtual-pointer tool (such as `wlrctl`) so the real right-click flow can be tested headless, with a guard that releases the keyboard whenever the popup isn't shown. | 4 |
| B-014 | Qt's threaded render loop gives every shell window its own render thread and GL context. With a bar and a dock on 2 outputs that's 4, about 27 MiB of the Phase 2 PSS (`performance.md`). `QSG_RENDER_LOOP=basic` measured 126 instead of 153 MiB, and 7 instead of 11 threads, but renders every window from the main thread one after another, which may cost smoothness on several high-refresh monitors. Needs the owner's decision and a check of animation smoothness on the real monitors first. | later |
| B-015 | Reduced motion: the tokens have `durationReducedMotion`, but there's no config setting yet, so every surface uses full motion. Add `motion.reduced` to the config and have the motion tokens follow it. | 4 |
| B-016 | A dock launch that fails (the app is missing or uwsm exits non-zero) only logs a warning. The design's toast arrives with notifications. Show it then. | 4 |
