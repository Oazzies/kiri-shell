# Testing

Automated UI testing of a desktop shell is costly and fragile, so the safety net has four
layers:

1. **Unit tests** (Qt Quick Test, `qmltestrunner`) for pure logic in `tests/qml/`. Quickshell
   types can't be loaded there (ADR 0002), so the logic worth testing lives in plain JS/QML
   modules.
2. **Static checks**: `scripts/check` runs `qmlformat`, `qmllint` and `shellcheck` at zero
   warnings, plus the unit tests. The pre-commit hook runs it.
3. **Smoke test**: `scripts/smoke` starts a headless labwc with 2 virtual outputs on a
   private D-Bus bus, launches the shell with no user config, and checks that:
   - the shell is alive;
   - there's one bar per output;
   - the log has no `WARN`/`ERROR`/`FATAL` lines, apart from the exact strings in
     `scripts/lib/known-warnings`, each of which has a backlog ID;
   - labwc and the shell shut down cleanly;
   - the host's systemd user environment is unchanged.

   `--screenshot FILE` also saves a PNG with grim.
4. **Manual checks** in the nested session (`scripts/dev`), using the checklists below. For
   visual changes, add a `grim` screenshot next to the design frame.

## Manual checklists

Each surface gets a checklist when it's built. Each checklist covers:

- the main flow;
- leaving the surface (Escape, a click outside, focus loss);
- the fail-soft cases that apply.

### Top bar (Phase 0: empty bar)

Run `scripts/dev --outputs 2` and check:

- [ ] A bar appears on each nested output, full width, at the top.
- [ ] Its height is 26 px: 25 px of `Tokens.panel` (`#DCD6C4`) and a 1 px
      `Tokens.border` (`#B8B19C`) bottom line. Check with
      `scripts/smoke --outputs 1 --screenshot .dev/bar.png` and sample rows 0–25.
- [ ] Maximised windows start below the bar (exclusive zone).
- [ ] Clicking the bar doesn't take keyboard focus from the focused window.
- [ ] A fullscreen window covers the bar (labwc hides the top layer under fullscreen).
- [ ] Saving a `.qml` file reloads the shell (hot reload). For `.js` files see backlog B-006.
