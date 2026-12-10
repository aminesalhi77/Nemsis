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
  Targets are 56x64 on desktop and 76x92 on small-screen layouts; gene names never wrap into tiny button text.
- Desktop gene filters share the roster heading at a compact size; small screens give them a separate wrapping row.
- Dark outlined search/dropdowns; existing sort/filter semantics retained.
- Roster targets roughly 224px per card, max six columns (five at 1280px), rather
  than up to eight narrow cards. Reference-derived navy/bronze frames replace the
  plain cards. A compact formation strip gives the roster more vertical space.
- Actual owned portraits, rarity, names, genes, level and HP remain live. Existing
  empty state and 12-instance pagination remain. Desktop formation/filters stay
  fixed above an independently scrolling roster; pagination lives in the sticky
  footer. Small/short screens scroll the entire body, with paging below the cards.

Asset reproduction (Pillow and numpy required):

```sh
python Scripts/tools/extract_reference_skin.py
```

This produces 22 small RGBA textures in `Assets/UI/ReferenceSkin/` with import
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
| Player feet | (500,414), (430,460), (360,506) |
| Enemy feet | (780,414), (850,460), (920,506) |
| Referee | (640,212), +/-6px bob, behind actors |
| Stadium lights | 2.8 texture scale, slow 0.18–0.30 energy cycle |
| World meters | 92px wide, no repeated name/exact HP text |
| Fighter height target | 150px / tier2 164px, existing width cap retained |
| Desktop action buttons | 72px high, 400px combined width at1280, utility controls alongside |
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

Godot 4.5.1 official-source headless build: all seven suites pass, **465 assertions**
(55 rig + 62 presentations + 100 attacks + 88 VFX + 18 gene picker + 62 playable +
80 squad). Main startup smoke has no resource/parse/script/runtime errors. Offline
scope/data/import/silhouette guards also pass. Older scope checks explicitly allow
only the newly authorized presentation functions; protected rules/attack/VFX files
remain byte-identical to the approved baseline.

New assertions cover compact Back buttons, eight medallion targets across seven
viewport sizes, five roster columns at1280px, actual medallion filter signals,
fixed desktop formation/paging, a fully visible first card and >=220px roster
viewport on three desktop sizes, all six feet on the platform top, six standing
silhouettes clear of side HUD, compact world meters, referee layer/position and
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


## PR parking / history reconciliation

PR38 remains open for later review; it is not merged. Its conflict was caused by
PR37 being squash-merged on main, while this working branch retained PR37's
original commits. `origin/main`35fc4f7 and the pre-refresh66bf336 had identical
trees. Merge51506ec reconciles that history with no game-file/tree changes; it
was pushed and GitHub reported MERGEABLE/CLEAN. No force-push or branch switch.
The second reference-composition iteration described above is saved locally in
the workspace, not pushed into the parked PR yet.
