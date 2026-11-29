# ADR 0009: a static shader skins app icons

- Status: superseded by ADR 0010 (2026-12-08); accepted by the owner on 2026-12-07
- Date: 2026-12-07

## Context

The design draws app icons as Kiri's own flat glyphs. Until Phase 9 the shell had eleven
hand-drawn ones, for the default pinned apps; every other app showed its own colourful icon.
The owner asked for a skin that applies to any app's icon at once, instead of icons drawn
one by one.

The project's rules say "no shaders", aimed at work that runs every frame: animated
wallpapers and effects.

A prototype on real icons (Firefox, Steam, Dolphin, Discord, Ghostty, System Settings,
YouTube Music) compared four skins:

| Skin | Result |
|---|---|
| A paper silhouette in an ink tile (the design's rule taken literally) | Full-bleed icons become blank shapes |
| Duotone: each pixel's lightness mapped from ink to paper, keeping the icon's own shape | Every app stays recognisable |
| Two-tone cut-out in an ink tile | Closest to the drawn glyphs, ragged on detailed icons |
| Duotone in a paper tile | Uniform, recognisable |

The owner chose the duotone with the icon's own shape, applied live.

## Decision

- An exception to "no shaders": one fragment shader (`src/components/shaders/duotone.frag`)
  maps an icon's lightness onto two palette colours. It's used by `AppIcon` only.
- It is static: the scene graph draws it when the icon, its size or the palette changes,
  never on a timer or an animation.
- The compiled shader (`.qsb`) is committed next to its source, and `scripts/check` fails if
  it's stale.
- It applies to icons the shell draws: dock, launcher, notifications, tray. Other apps'
  windows keep their own icons.

## Consequences

- Any app gets the skin the moment it appears, with nothing generated on disk.
- Kiri's hand-drawn app glyphs and their entries in the generated icon theme go.
- Every skinned icon costs one small texture. Phase 9 measures it.
