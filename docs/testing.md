# Testing

Automated UI testing of a desktop shell is costly and fragile, so the safety net has four
layers:

1. **Unit tests** (Qt Quick Test, `qmltestrunner`) for pure logic in `tests/qml/`. Quickshell
   types can't be loaded there (ADR 0002), so the logic worth testing lives in plain JS/QML
   modules.
2. **Static checks**: `scripts/check` runs `qmlformat`, `qmllint` and `shellcheck` at zero
   warnings, plus the unit tests. The pre-commit hook runs it.
3. **Smoke test**: `scripts/smoke` starts a headless labwc, launches the shell, and checks
   that it's alive and that the log is clean.
4. **Manual checks** in the nested session (`scripts/dev`), using the checklists below. For
   visual changes, add a `grim` screenshot next to the design frame.

## Manual checklists

Each surface gets a checklist when it's built. Each checklist covers:

- the main flow;
- leaving the surface (Escape, a click outside, focus loss);
- the fail-soft cases that apply.
