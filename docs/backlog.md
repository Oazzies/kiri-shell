# Backlog

These are notes for work that is known but not yet scheduled. Any `TODO` in the code must
point to an entry here, by its ID.

| ID | Note | Phase |
|---|---|---|
| B-001 | The design export doesn't include its runtime (`support.js`), so pages don't open in a browser. Ask for a full export if visual review in a browser is needed. | any |
| B-002 | The Dusk and Auto themes (Controls → Theme) aren't designed. | later |
| B-003 | Quickshell's Polkit module could replace `polkit-kde-agent` with an agent in the design's style. It needs an ADR. | later |
| B-004 | Test HDR on labwc's Vulkan renderer on NVIDIA (DP-2 is HDR capable). | after 1 |
| B-005 | **Quickshell built against Qt 6.12.0, system has Qt 6.12.1.** `qs` warns this "is likely to cause crashes" and asks for a rebuild. Both repo builds (CachyOS `0.3.2-1.1` and Arch `0.3.2-1`, built 2026-10-08) predate Qt 6.12.1 (built 2026-11-25). Options: wait for a packager rebuild, or rebuild locally from the Arch PKGBUILD (needs the owner's go, since it installs a package). It must be resolved before any real-session use (Phase 1). Until then `scripts/lib/known-warnings` tolerates this exact message in the smoke test. | before 1 |
| B-006 | Editing a `.js` file doesn't trigger Quickshell's hot reload; editing any `.qml` file does. Cause: in v0.3.2 `QmlScanner` skips non-directory imports before its `.js` branch (`src/core/scan.cpp`), so JS files are neither watched nor linked into the tooling tree. Workaround: save a `.qml` file after editing JS. Not yet reported upstream. | any |
| B-007 | The pre-commit hook runs `scripts/check` on the working tree, not on the staged snapshot, so unstaged fixes can mask a broken commit. Consider checking a `git stash --keep-index` snapshot. | later |
| B-008 | A config file created in a `~/.config/greige/` folder that didn't exist at start-up isn't picked up until restart, because Quickshell's FileView can't watch a missing folder. Fix: the install script (Phase 1) creates the empty folder. | 1 |
| B-009 | **Design conflict in `Motion.dc.html`, owner to decide.** The Durations panel has four steps and puts the toggle knob under Instant (120), notifications under Quick (200) and minimise under Base (280). The animated examples on the same page use Toggle 160, Notification 240 and Minimise 320. `Tokens.qml` follows the examples (`durationToggle` 160, `durationNotification` 240, `durationMinimise` 320). Minimise can't be built on labwc either way. Needed before toggles and notifications are built (Phases 2–4). | before 2 |
