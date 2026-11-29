# ADR 0010: app logos converted to Kiri's style

- Status: accepted (the owner, 2026-12-08)
- Date: 2026-12-08
- Supersedes: ADR 0009

## Context

ADR 0009's duotone shader kept every app recognisable, but the owner found the result a
monochrome wash, not the design's look. The design (`design/Icons.dc.html`) draws an icon as
one solid ink shape with its glyph cut out, and said "Brands: never copy a logo", replacing
a brand with a metaphor (Steam a controller, Chrome a globe). That was the design's choice,
not a legal need: a desktop showing an app's own icon to stand for that app is ordinary.
The owner overrides it: an app keeps its own logo, drawn in Kiri's style.

A prototype on 16 of the owner's apps converted each colour icon into an ink shape with the
logo cut out: by the colour of its background plate (Discord, YouTube Music), or else by
its light and dark parts with a threshold of its own (Steam, Overwatch). Flat logos came
out well, detailed ones roughly (Firefox, Dolphin), cover art not at all (game icons Steam
makes from a game's artwork).

## Decision

- `scripts/kiri-icons` converts an app's icon once into two images, ink for Kiri and for
  Dusk, with the logo cut out (transparent), and caches them under
  `$XDG_CACHE_HOME/kiri-shell/icons/`. The shell asks for icons it hasn't got and shows the
  cached files; it draws them as plain images.
- An icon that doesn't convert well shows the app's initials cut out of the design's
  container for its kind (circle, screen, page or tool, rule 1 of the design).
- The config's `icons.apps` gives an app another source (an icon name or a file) or the
  initials, for results the owner doesn't like.
- The shader of ADR 0009 is removed; "no shaders" holds again without exception.
- Shell only: other apps' windows keep their own icons.
- `design/Icons.dc.html`'s brand rule is replaced by the owner's: brands keep their logo,
  drawn in Kiri's style.

## Consequences

- Icons match the design's flat ink look in both colour themes, and stay recognisable.
- The first time an app's icon is shown, it takes a fraction of a second to convert, in the
  background; until then the generic app glyph shows.
- Detailed logos lose detail; some apps need an override.
- The converter needs `rsvg-convert` (librsvg), which renders SVG icons and the initials.
