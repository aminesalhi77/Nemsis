# Part 4 — Collection, codex, island and arena presentation

## Scope / compatibility

Visual changes only. `GameManager.gd`, `TurnManager.gd`, `CharacterStats.gd`,
`BuildingManager.gd`, `CombatVisualController.gd` and the shared `UIManager.gd`
are untouched. Existing scene/script UIDs and scene node `unique_id`s are retained.
Roster/codex scenes build their controls from scripts; their existing root-only
`.tscn` files do not require replacement.

- Arena floor: Y 330 → 450. All six formation roots: +120 (feet 544/578/612).
- Referee: base Y 150 → 100; display scale multiplied by 0.8 (105.6px target height).
- Matched dark pillars are stage-parented at Z 10. Combat HUD remains CanvasLayer 20.
- Arena setup finds nodes already reparented under `CombatStage`; it no longer
  creates another floor/referee/light or an unscaled foreground container.
- Grid remains radius 13, with the same buildability/inverse mapping methods.
  Width stays 64; height is `64 * 380 / 552` (~44.058). Tile outer vertices are
  fitted to a measured grass diamond centered at (632,520), half-size (552,380)
  in the 1254px island image. This excludes the cliff volume. Independent axis
  fitting also supports inspector tile-aspect overrides.
- The deterministic 112-prop perimeter at radius 14 is **cosmetic only**: no
  input, collisions, occupancy registrations, gameplay RNG, saves or style score.
  Pines dominate the back; low rocks preserve the foreground sightline.
- Codex uses a larger quiet slate shell, 40/60 desktop columns, a fitted animated
  portrait with name/level/rarity underneath, icon stats, independent trait/lore
  panels, and a horizontal Level Up / Evolve / Close footer. Lore scrolls locally;
  an outer overflow scroll handles short/narrow screens. Below 900px the columns
  stack. No Control scale hacks or anchored-Control position tweens.
- Roster uses rarity frames and a separate cyan selection border, full-silhouette
  avatars, centered inspector, readable XP labeling and grouped feed/merge controls.
  Existing selection/repeated-click/double-click behavior and transaction handlers
  are retained. Long dropdown text clips rather than widening the modal.
- Evolve remains disabled: there is no evolution mechanic to wire up. Existing
  level-up costs, max-level checks, feed restrictions and merge predicates remain.
- Codex health is presented as base capacity (full gauge with the actual HP value),
  not as a fictitious injury against a hardcoded 900 maximum. Mana retains the
  existing 100-point display. These are presentation changes, not stat mutations.

## New generated assets

All 13 images were generated on pure #FF00FF magenta with black outlines, keyed
and edge-despilled offline, and stored as transparent RGBA PNGs with import sidecars.
The source generations and scratch previews are deliberately not checked in.

`Assets/UI/Collection/`:
- `UI_Card_Frame_{Legendary,Epic,Rare,Common}.png`: 384×512 empty portrait rims.
- `UI_Stat_{HP,ATK,DEF,SPD}.png`: 96×96 heart/sword/shield/winged-boot icons.
- `UI_Detail_Slate_Panel.png`: quiet nine-slice navy/slate panel.

Environment:
- `Assets/Environment/Foreground/Arena_Dark_Pillar.png`
- `Assets/Environment/Decorations/Edge_{Pine_Tree,Crystal_Cluster,Mossy_Rock}.png`

Existing chamfer panel, bold font and button skins are reused. The collection's
primary button uses the existing rectangular gold combat skin, not the menu's
wide pointed PLAY plaque. This leaves enough label space in the three-button footer.

## Verification performed

```
python Scripts/tools/check_part4_visuals.py --base 35d7de9
# PASS: 139 existing functions unchanged; formation is exactly +120.
# PASS: roster inspector code differs only in display strings; selection callback retained.
# PASS: codex action predicates and transaction handler retained.
# PASS: gameplay managers/controller/shared theme identical to merged Part 3.
# PASS: grid calibration, inverse mapping and cosmetic perimeter uniqueness.
# PASS: 13 asset alpha/key/import checks.
# PASS: offline horizontal geometry and font checks at seven viewport sizes:
# 1920x1080, 1280x720, 1024x768, 900x600, 844x390, 390x844, 360x800.
```

All six touched/new GDScript files pass `gdparse`. An additional external static
analyzer (`@gdscript-analyzer/core` 0.6.1, installed outside the project) reports no
diagnostics in the five collection/map scripts. It reports the same six syntax
findings in both baseline and current `CombatScene.gd`, around the unchanged
awaited callable/attack sequence; `gdparse` accepts both. These findings were not
silenced by changing combat logic.

An offline Pillow composite of the actual island, projected grid and new props
was visually inspected. It is **not** an engine screenshot or runtime proof.

### Runtime limitation / required engine QA

No Godot executable is installed in this sandbox. Downloading the official engine
release failed at its asset host (EOF), so engine import, launch, container layout,
rendering and interaction tests could not be performed here.

Before merging, open the project in Godot and verify:

1. Import assets, launch `Scenes/worldmap.tscn`; confirm no errors in the debugger.
2. Open roster at the seven sizes above. Select every rarity; repeat-click/open
   codex; resize across 900px without reopening. Inspect long names and dropdowns.
3. Codex: ensure the entire mutant remains visible through all eight idle frames;
   name/level/rarity sit below it; inspect four icon stats, actual HP/mana labels,
   long traits/lore, scrolling, and the three footer buttons on narrow screens.
4. Confirm poor/max-level states, existing gold charges, feed minimum-squad rule,
   existing merge eligibility and unchanged disabled Evolve behavior.
5. Place a building at each edge and several corners; confirm cursor/grid inverse
   mapping, placement overlay, buildability and restored saves remain aligned.
   Decorations must not consume clicks or appear in occupancy/save data.
6. Enter combat; verify only one floor/referee, six fighter slots at +120, matched
   corner pillars behind HUD, scaled/moved referee, working target hitboxes,
   attack choreography, replay and retreat. Check the front row against the HUD
   at short landscape sizes; an offline design-space clearance is not runtime proof.
