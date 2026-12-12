# Separate island grids: implementation groundwork

`SeparateIslandGrids.gd` provides independent local-coordinate grids keyed by
island ID. Each has its own origin, two projected tile axes and grid size.
Footprints must fit completely within one island; occupied cells are separated
by island ID. Pointer projection returns an island ID and local cell, and
rejects points outside all grids or within overlapping grid projections. The
portal island and bridges should have no grid.

The test fixtures are **illustrative only**, not calibrated to the actual art.
No production tile counts, origins, island IDs, masks, or save mappings are
claimed. Rectangular grids require careful placement entirely inside the grass;
if an island needs irregular borders, a per-cell mask must be added before use.
The 4x4 footprint requirement is covered by the example, but available space
for existing real bases remains unverified.

The current world uses a single global grid and serialized global coordinates.
This module is not wired to it. Safe integration still requires reviewing the
island art, calibrating and visually testing each surface and camera, auditing
and explicitly resolving legacy saves without data loss, updating occupancy,
previews, movement, cancellation and upgrades together, and persisting the
island identity safely. The old moving portal remains untouched. Never switch
maps or write migrated saves just because this helper exists.

`test_separate_island_grids.gd` is a manual Godot test; it was not run here.
Static and independent numeric checks do not prove engine behavior, actual
artwork alignment, capacity, or save compatibility.
