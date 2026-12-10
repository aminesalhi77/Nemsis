# Select Squad + arena composition refresh

## Direction and scope

Uses the user's supplied Nano Banana sheet, archived unchanged as
`references/ref_ui_direction_20261210.png`. This is **reference artwork**, not a
screenshot of the implemented screen. The four `screenshots/Screenshot_20261210_*.png`
files are unchanged **before** screenshots supplied by the user, not after renders.

Implementation is Godot-native: existing `SquadSelectUI.tscn`/CanvasLayer,
containers, Button/OptionButton/LineEdit, focus/toggle signals and live owned data.
No flattened screenshot UI, invented portraits, sample HP values or foreign gene
names are used. No additional generated concept artwork was used.

## Select Squad

- Text-free nine-slice gold/blue/bronze/red frames extracted from the supplied
  reference. Gold Start, bronze Back/Clear/Reset, red Remove, blue utility actions.
- The inherited horizontal EXPAND flag no longer inflates Back/Clear/Reset.
- Seven round native gene filters plus ALL: extracted metal rims and glyphs,
  Godot-drawn discs, native captions, visible hover/selection/keyboard-focus rings.
  Each target is 76x92; gene names never wrap into tiny button text.
- Gene filters have their own wrapping row instead of competing with the heading.
- Dark outlined search/dropdowns; existing sort/filter semantics retained.
- Roster targets roughly 224px per card, max six columns (five at 1280px), rather
  than up to eight narrow cards. Selected formation slots have more vertical room.
- Actual owned portraits, rarity, names, genes, level and HP remain live. Existing
  scroll body, sticky footer, empty state and 12-instance pagination remain.

Asset reproduction (Pillow and numpy required):

```sh
python Scripts/tools/extract_reference_skin.py
```

This produces 19 small RGBA textures in `Assets/UI/ReferenceSkin/` with import
sidecars. The source remains outside runtime imports via `references/.gdignore`.
The extractor removes central painted button labels and medallion text; native
controls supply the real labels. A missing sidecar for the existing bundled
`GameFont_Bold.ttf` is also included so direct runtime loads resolve its importer.

## Arena: one 1280x720 composition

Keep the actual transparent stone platform, stadium, animated announcer and
approved fighters. Do not replace them with a generated flattened arena.

| Element | New stage-space arrangement |
| --- | --- |
| Floor texture origin | (640, 470), existing 1126px width / 0.92 vertical ratio |
| Player feet | (480,423), (415,455), (350,487) |
| Enemy feet | (800,423), (865,455), (930,487) |
| Referee | (640,212), +/-6px bob, behind actors |
| Stadium lights | 2.8 texture scale, slow 0.18–0.30 energy cycle |
| World meters | 92px wide, no repeated name/exact HP text |
| Desktop side cards | 17% viewport width, clamped 176–260px |

The floor image has substantial transparent padding **and a deep front wall**.
Previously feet at y544/578/612 were placed against its image bounds rather than
its visible stone top. New feet are conservatively inside the top-surface ellipse.
The referee no longer floats behind the top turn strip. Narrower side columns
open space for the outer fighters; exact names/HP/stats remain in those cards.

Ground rarity rings shrink from ~172px to 88px wide; the active ring from 232px to
104px. Add a small contact shadow, soften rarity/mana glow and preserve all status
semantics. No attack choreography, targeting, damage, mana, roster ownership,
saves, economy, opponent generation or approved animation/VFX assets are changed.

## Validation and review boundary

Godot 4.5.1 official-source headless build: all seven suites pass, **447 assertions**
(55 rig + 62 presentations + 100 attacks + 88 VFX + 18 gene picker + 60 playable +
64 squad). Main startup smoke has no resource/parse/script/runtime errors. Offline
scope/data/import/silhouette guards also pass. Older scope checks explicitly allow
only the newly authorized presentation functions; protected rules/attack/VFX files
remain byte-identical to the approved baseline.

New assertions cover compact Back buttons, eight medallion targets across seven
viewport sizes, five roster columns at 1280px, actual medallion filter signals,
all six feet on the platform top, compact world meters, referee layer/position and
restrained initial lighting. Existing full normal-3v3 manual attack tests still
execute all six deliveries with real damage/mana.

**This is not graphical signoff.** The sandbox engine has no graphics backend.
Headless node/geometry tests cannot certify final overlap, lighting or visual
fidelity. Baseline screenshots and the source reference must not be presented as
new engine renders. Review in the user's usual graphical Godot build:

1. Fight -> Select Squad, select/remove three actual owned instances.
2. Check gene filters, keyboard focus, search/sort, Clear/Reset/Auto-fill and Back.
3. Resize to desktop, short landscape and portrait; verify scrolling/footer.
4. Start a normal battle; inspect feet, platform rim, referee and side-card clearance.
5. Play all six approved attacks; confirm status badges, target selection, full
   mana, defeated units and the compact attached defeat remain readable.

The reduced headless engine still reports existing dummy-physics/UID path-fallback,
anchored-Control and shutdown ObjectDB warnings. The gene-picker's three-resources
shutdown error was reproduced on the approved baseline before this refresh.
