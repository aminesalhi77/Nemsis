# Island world-coordinate adapter

The existing playable map and building manager use global `Vector2i` cells.
`IslandWorldAdapter.gd` bridges disjoint, globally-addressed regions to each
island's local cells and art coordinates. It rejects overlapping global regions,
gaps and masked cells, validates a complete footprint inside one island, and
returns tile centers for compatibility with the existing `map_to_world` anchor
convention. Ambiguous projected art points are rejected by the local grid helper.
The isolated prototype routes pointer coordinates through this adapter.

The prototype's global origins `(0,0)`, `(20,0)`, `(40,0)` are separate global namespaces, not compatible with legacy grounded save
coordinates without the migration described below.
Actual art scaling, world coordinates, camera limits, tile masks and capacity
need calibration. The playable `WorldMap` can now configure the adapter for the opt-in island
layout; see `Floating_Islands_Integration.md`. The old layout remains active
until migration is confirmed. Real-save, interaction and rendering validation
remain necessary.

`test_island_world_adapter.gd` is a manual Godot test of synthetic coordinates.
Static checks and `gdparse` do not verify runtime types, rendering, art alignment,
touch input, or migration safety. No Godot runtime was used for this part.
