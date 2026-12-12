# 02 — More safe buildable tiles

**Status:** provisional implementation; awaiting PC visual review. **Depends on:** step 01's stable artwork and coordinates. **Review gate:** user tests placement before step 03.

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

## Work in progress — awaiting user visual review

The front island's rectangle was extended from 8×8 to 9×9: **17 additional cells**, for 194 total (64 + 81 + 49). No island origin, axis or global namespace changed; all old cells retain the same coordinates and centers. The other two grids were not extended: sampled expansions had pixels outside the green/opaque filter near their margins. The new front cells were sampled at 49 points each, including a 10% margin outside each tile diamond; all passed the numerical green/opacity filter. This does not prove grass continuity or usable clearance for every sprite, nor does it prove visual placement is correct.

The coordinate/grass model, existing sampled-grass, adapter, migration-draft, placement-policy and integration/packing checks passed, along with `gdparse`. The integration model uses the new sizes; there was no engine, actual save, upgrade, collision, touch or rendering test. Existing 4×4 footprints still fit the enlarged rectangle, but whether an individual building can upgrade depends on occupancy. Review placement and movement on the 17 added cells, all edges and save/reload with a backup. Step 01's visual review also remains outstanding.
