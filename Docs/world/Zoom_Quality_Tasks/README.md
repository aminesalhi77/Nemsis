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
2. **Make edge-ready high-detail master** — develop from the same selected concept and preserve exact original, with a clean mask, transparency and fringe safeguards. Work on a non-live candidate and preserve foreground details. Review the result before integrating.
3. **Zoom detail prototype** — measure a high-detail master against actual camera range; prototype tiled levels or mipmaps where appropriate, including texture gutters, seams and bounded mobile memory. Tile streaming saves memory, not magic detail. If source resolution cannot satisfy target, stop and propose specific options.
4. **Safe alignment and placement** — calibrate concept to existing grid, portal and buildings; audit new cell boundaries and every old saved coordinate. Use opt-in migration only if identity-preserving alignment is impossible; no unreviewed save mutation. All visual placement needs user approval.
5. **Better animated space artwork** — improve background design while keeping the animated layers, blinking stars and smaller ships; keep movement and visual separation behind the island. Confirm style with user if not established.
6. **Integration and PC/mobile review** — test static guards and user-run Godot checks, including green/white fringe on contrasting backgrounds, zoom in/out, tile seams, memory and performance, all islands' placement, portal, and backed-up saves. Merge only according to user authorization after implementation; report all untested items honestly.

A step is not visually approved until the user confirms it. Keep measurements, source dimensions, methods, hashes, and limitations in the task documents.
