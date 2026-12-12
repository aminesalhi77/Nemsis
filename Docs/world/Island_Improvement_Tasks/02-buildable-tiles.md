# 02 — More safe buildable tiles

**Status:** not started. **Depends on:** step 01's stable artwork and coordinates. **Review gate:** user tests placement before step 03.

## Reasoning and objective

The user wants more **capacity**, not merely bigger spacing. `Scripts/World/FloatingIslandLayout.gd` currently defines separate 8×8, 8×8 and 7×7 grids. They occupy provisional conservative rectangles; extra cells must be justified against the actual current grass surface and must not cross cliffs, portal, bridges or other islands. Simply expanding a rectangle may add invalid cells or overlap buildings.

## Tasks

- [ ] Measure usable grass on the existing art and audit grid axes, anchors, disjoint global namespaces, adapter mappings, camera boundaries, save loading, migration preflight, building footprints, growth and collisions. Establish the existing cell count and capacity.
- [ ] Find safe additional contiguous cells or a carefully supported mask/shape only where the whole footprint fits on grass, with appropriate edge margin. Use interior sampling and alpha/grass checks as a preliminary filter, not a visual guarantee. If insufficient space exists on the unchanged art, report the limit and request a design decision rather than placing tiles in space or secretly changing the map.
- [ ] Keep every existing valid cell mapped to the same world coordinates and maintain all namespace boundaries; ensure no overlap between islands. Do not shrink an old building footprint. Existing island saves must still load unchanged, and grounded saves must retain their safety behavior. If any mapping/serialized positions must change, stop and design an explicit, backup-verified migration separately.
- [ ] Ensure larger Town Hall and Gold Mine footprints have safe room to upgrade and that placement, move, rotation, selling, cancellation, collision and save/load continue to work. Keep grid hidden outside placing/moving. Recheck migration capacity and map conversions.
- [ ] Add/update static and model tests for old-cell invariance, namespaces, round trips, sampled new-cell footprints, existing save examples, overlap rejection, boundary capacity and upgrade growth. Record exact old/new counts and limits.

## Acceptance and review

More usable cells are demonstrated without moving or losing existing buildings. The user checks tile outlines, placement and growth at edges, moving/cancel, save/reload and mobile touch. Static samples do not prove visual alignment or real-save safety; back up saves before testing.
