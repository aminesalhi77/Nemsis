# Separate island grids: implementation groundwork

`SeparateIslandGrids.gd` provides independent local-coordinate grids keyed by
island ID. Each has its own origin, two projected tile axes and grid size.
Footprints must fit completely within one island; occupied cells are separated
by island ID. Pointer projection returns an island ID and local cell, and
rejects points outside all grids or within overlapping grid projections. The
portal island and bridges should have no grid.

The helper's test fixtures are illustrative. The opt-in island world uses
three art-calibrated rectangular regions and globally namespaced coordinates;
optional per-cell whitelists support irregular borders. Sample-based checks
cannot prove all edges are correct. The migration and available space for real
bases remain unverified in Godot; see `Floating_Islands_Integration.md`.
The moving portal remains a separate visual, not a placement area.

`test_separate_island_grids.gd` is a manual Godot test; it was not run here.
Static and independent numeric checks do not prove engine behavior, actual
artwork alignment, capacity, or save compatibility.

## Trial artwork sampling

`verify_trial_island_grass.py` samples 25 interior points per provisional
tile from the prototype's three rectangular grids. The current candidate
samples 64, 64 and 49 tiles respectively. Each sample was opaque and had a
green-toned source pixel. This is a weak heuristic: it does not inspect every
point, prove the perimeter clears decor, establish building fit or capacity,
or replace visual review. Grid masks remain optional until calibrated.
The same provisional layout is used by the opt-in island world and needs PC review.
