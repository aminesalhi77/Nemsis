# Island world-coordinate adapter

The existing playable map and building manager use global `Vector2i` cells.
`IslandWorldAdapter.gd` bridges disjoint, globally-addressed regions to each
island's local cells and art coordinates. It rejects overlapping global regions,
gaps and masked cells, validates a complete footprint inside one island, and
returns tile centers for compatibility with the existing `map_to_world` anchor
convention. Ambiguous projected art points are rejected by the local grid helper.
The isolated prototype routes pointer coordinates through this adapter.

The prototype's global origins `(0,0)`, `(20,0)`, `(40,0)` are **temporary
identifiers**, not compatible with current map-radius rules or legacy saves.
Actual art scaling, world coordinates, camera limits, tile masks and capacity
need calibration. The playable `WorldMap` and `BuildingManager` are not yet
wired to the adapter. Production integration must update placement, movement,
upgrade, preview, occupancy and serialization consistently, and must not
silently move, discard or overwrite existing saved buildings.

`test_island_world_adapter.gd` is a manual Godot test of synthetic coordinates.
Static checks and `gdparse` do not verify runtime types, rendering, art alignment,
touch input, or migration safety. No Godot runtime was used for this part.
