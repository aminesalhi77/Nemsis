# 05 — Correct building colors and add subtle map lighting

**Status:** provisional implementation; awaiting PC visual review. **Depends on:** earlier art, space and placement review. **Review gate:** user checks buildings in normal, placement and move states.

## Reasoning and objective

The user reports unwanted red/blue color and low opacity on some buildings; this is a problem to fix, not a request for red/blue lighting. `Building.gd` uses a faction tint on Town Hall and translucent valid/invalid placement ghosts; some scene sprites also have authored modulation. These are possible contributors, not a confirmed diagnosis of every case. Add a subtle building lighting shader suited to the map without obscuring the original art or changing gameplay.

## Tasks

- [ ] Audit sprite alpha, scene modulation, faction tint, ghost states, restored/moved buildings, material inheritance, level visuals and shadows. Identify where unwanted color/opacity could arise and ensure a ghost always returns to normal after placement, cancel and restore. Ask for specific examples if code cannot identify the reported symptom.
- [ ] Correct inappropriate tint/opacity for **placed** buildings while keeping legible valid/invalid placement feedback. Preserve faction/gameplay data even if whole-building color tint is removed or reduced. Avoid changing authored textures without evidence.
- [ ] Add a restrained, reusable lighting shader/material to the relevant building sprite only, not labels, UI or shadows. Preserve sprite alpha, scene/level-specific visuals, sprite flipping, original material behavior and Godot blending. Fit the island environment without making all buildings red, blue or transparent; retain adaptive ground shadows.
- [ ] Check initialization, ghosts, normal placed state, moving/cancellation, level changes, save/restore, all building types, grounded map and any shader/material conflicts. Keep shader costs reasonable for mobile. Add static checks; do not claim rendering is verified without Godot.

## Acceptance and review

User checks solid buildings for natural colors and subtle light across multiple buildings/levels, including Town Hall, valid/invalid placement, move/cancel and reload. Confirm badges and shadows are unaffected and mobile performance remains acceptable. Report any remaining issue with examples.

## Work in progress — awaiting user visual review

Code inspection found that whole-Town-Hall tint came from faction color, and five scenes applied extra sprite modulations; placement ghosts use alpha 0.65. The static inspection does not establish that these were the cause of every user-reported case. Placed building root modulation now returns to opaque white rather than faction color, while faction data and faction-change API remain intact. Five scene-level sprite tints were removed so their original source textures show through; some of those buildings reuse the same source texture, so they may now look more alike. Placement ghosts retain the existing green/red translucent feedback and `set_ghost_mode(false)` restores white after move, cancel, placement or restore.

A shared sprite-only `BuildingIslandLight` material applies a mild neutral vertical brightness gradient for the floating layout; it does not write alpha or modify labels and shadows. It is applied only if the sprite has no material and does not inherit one, so custom materials are not overwritten. Grounded worlds do not receive the new lighting shader, although neutral placed colors apply there too. Lighting and materials require real Godot shader compilation and visual review; these were not performed.

Static checks covering the shader text, scene tints, ghost reset, save restoration path, growing-building model, shadows, placement and island integration passed; `gdparse` passed Building.gd. The initial system-Python growing-buildings run failed because Pillow was missing; rerunning using the available check environment passed. No actual building placement, save, shader render or performance test was run. If color or transparency remains, ask for a screenshot identifying the building and whether it was being placed or moved.
