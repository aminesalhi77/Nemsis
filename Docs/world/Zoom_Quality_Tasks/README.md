# Floating islands: zoom quality, edges and space

The user selected `Assets/Environment/Source/FloatingIslands/Zoom_Concept_Reference.png` as the common visual reference. Keep the selected concept consistent throughout these tasks; do not regenerate or replace it silently. Its geometry differs from the live map, and it is not yet usable as a drop-in texture. The original selected file in `Concepts/` remains untouched.

## Workflow and safety

- Work on one numbered task at a time, explain the reasoning before coding and stop for the user to type **c** before the next task. Follow the user's current branch rules, fetch/compare `origin/main` first, never force-push, and do not stage unrelated user icon changes or `Concepts/` wholesale.
- Do not run/build Godot, headless Godot or capture screenshots. Static, numerical and offline image checks only. The user visually checks on their PC. Distinguish what was measured from visual assumptions.
- Keep the existing playable map, portal effect, building coordinates, grid, saves, placement and gameplay intact until a separately reviewed and validated integration. No silent building relocation, data loss or save reset.
- Raster images cannot provide infinite sharpness: tiled image levels improve memory and use existing detail, but don't invent missing detail. Never claim SVG-like infinite or lossless zoom for generated raster art. Any proposed zoom limit or visual compromise requires disclosure.
- Keep the existing animated stars and moving ships the user liked. The visual design of the space backdrop needs improvement separately.

## Sequence

1. **Assess source and zoom budget** — complete as an offline audit; see `01-resolution-audit.md`.
2. **Make edge-ready high-detail master** — [transparent candidate drafted](02-edge-candidate.md), not production-ready or a high-detail master. Review/refine mask and preserve foreground details before integration.
3. **Zoom detail prototype** — [offline tiling](03-tile-prototype.md) and [four section detail trials](03b-detail-section-trials.md) are prepared. A [4096px composite draft](03c-composite-draft.md), [provisional alpha version](03d-composite-alpha.md), and [full-resolution tile/viewport model](03e-fullres-tile-model.md) are prepared, and an [isolated tiled-rendering prototype](03f-tiled-preview.md) are prepared, but they are not natively high-resolution, visually approved or integrated; runtime behavior and memory remain untested.
4. **Safe alignment and placement** — [initial offline audit](04-alignment-audit.md) and [isolated visual review scene](04b-alignment-review-scene.md) are prepared; alignment and affected tiles remain unapproved. Keep existing coordinates and require visual checks before any integration or separately approved migration.
5. **Better animated space artwork** — [selected dark-fantasy background wired to the floating-island world](05-fantasy-space-preview.md), with separate code-driven stars, dust, shooting star and ships. Godot visual testing pending.
6. **Integration and PC/mobile review** — [background integrated; island-art blockers remain](06-integration-status.md). Test green/white fringe, zoom, seams, performance, placement, portal and backed-up saves before art integration or completion.

A step is not visually approved until the user confirms it. Keep measurements, source dimensions, methods, hashes, and limitations in the task documents.
