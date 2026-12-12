# Floating islands: zoom quality, edges and space

The user selected `Assets/Environment/Source/FloatingIslands/Zoom_Concept_Reference.png` as the common visual reference. Keep the selected concept consistent throughout these tasks; do not regenerate or replace it silently. Its geometry differs from the previous live map; it is mapped into the existing world using a provisional affine transform, not used as a drop-in texture. The original selected file in `Concepts/` remains untouched.

## Workflow and safety

- Follow the user's current workflow and branch rules; fetch/compare `origin/main` first, never force-push, and do not stage unrelated user icon changes or `Concepts/` wholesale.
- Do not run/build Godot, headless Godot or capture screenshots. Static, numerical and offline image checks only. The user visually checks on their PC. Distinguish what was measured from visual assumptions.
- At the user's request, the selected island candidate is now shown in the floating world for final review. Preserve portal effect, building coordinates, grid, saves, placement and gameplay; do not silently relocate buildings, migrate data or reset saves.
- Raster images cannot provide infinite sharpness: tiled image levels improve memory and use existing detail, but don't invent missing detail. Never claim SVG-like infinite or lossless zoom for generated raster art. Any proposed zoom limit or visual compromise requires disclosure.
- Keep the existing animated stars and moving ships the user liked. The visual design of the space backdrop needs improvement separately.

## Sequence

1. **Assess source and zoom budget** — complete as an offline audit; see `01-resolution-audit.md`.
2. **Make edge-ready high-detail master** — [transparent candidate drafted](02-edge-candidate.md), not production-ready or a high-detail master. Review/refine mask and preserve foreground details before final approval.
3. **Zoom detail prototype** — [offline tiling](03-tile-prototype.md) and [four section detail trials](03b-detail-section-trials.md) are prepared. A [4096px composite draft](03c-composite-draft.md), [provisional alpha version](03d-composite-alpha.md), and [full-resolution tile/viewport model](03e-fullres-tile-model.md) are prepared, and an [isolated tiled-rendering prototype](03f-tiled-preview.md) are prepared, but they are not natively high-resolution, visually approved or integrated as a live tile streamer; runtime behavior and memory remain untested.
4. **Safe alignment and placement** — [initial offline audit](04-alignment-audit.md) and [isolated visual review scene](04b-alignment-review-scene.md) are prepared; alignment and affected tiles remain unapproved. Existing coordinates are retained; require visual checks and separately approved migration before treating the mapping as validated.
5. **Better animated space artwork** — [selected dark-fantasy background wired to the floating-island world](05-fantasy-space-preview.md), with separate code-driven stars, dust, shooting star and ships. Godot visual testing pending.
6. **Integration and PC/mobile review** — [background and candidate island art wired; validation blockers remain](06-integration-status.md). Test green/white fringe, zoom, seams, performance, placement, portal and backed-up saves before completion.

A step is not visually approved until the user confirms it. Keep measurements, source dimensions, methods, hashes, and limitations in the task documents.
