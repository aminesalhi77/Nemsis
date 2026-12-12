# 05 — Correct building colors and add subtle map lighting

**Status:** not started. **Depends on:** earlier art, space and placement review. **Review gate:** user checks buildings in normal, placement and move states.

## Reasoning and objective

The user reports unwanted red/blue color and low opacity on some buildings; this is a problem to fix, not a request for red/blue lighting. `Building.gd` uses a faction tint on Town Hall and translucent valid/invalid placement ghosts; some scene sprites also have authored modulation. These are possible contributors, not a confirmed diagnosis of every case. Add a subtle building lighting shader suited to the map without obscuring the original art or changing gameplay.

## Tasks

- [ ] Audit sprite alpha, scene modulation, faction tint, ghost states, restored/moved buildings, material inheritance, level visuals and shadows. Identify where unwanted color/opacity could arise and ensure a ghost always returns to normal after placement, cancel and restore. Ask for specific examples if code cannot identify the reported symptom.
- [ ] Correct inappropriate tint/opacity for **placed** buildings while keeping legible valid/invalid placement feedback. Preserve faction/gameplay data even if whole-building color tint is removed or reduced. Avoid changing authored textures without evidence.
- [ ] Add a restrained, reusable lighting shader/material to the relevant building sprite only, not labels, UI or shadows. Preserve sprite alpha, scene/level-specific visuals, sprite flipping, original material behavior and Godot blending. Fit the island environment without making all buildings red, blue or transparent; retain adaptive ground shadows.
- [ ] Check initialization, ghosts, normal placed state, moving/cancellation, level changes, save/restore, all building types, grounded map and any shader/material conflicts. Keep shader costs reasonable for mobile. Add static checks; do not claim rendering is verified without Godot.

## Acceptance and review

User checks solid buildings for natural colors and subtle light across multiple buildings/levels, including Town Hall, valid/invalid placement, move/cancel and reload. Confirm badges and shadows are unaffected and mobile performance remains acceptable. Report any remaining issue with examples.
