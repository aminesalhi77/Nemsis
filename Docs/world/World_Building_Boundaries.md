# Shared building-placement boundary hook

`WorldMap.is_footprint_on_map` is now the common boundary check used by new
placement, movement, expanding buildings, and obstacle registration. With its
island adapter unset (the grounded-world configuration), it checks the same
existing `map_radius` square and rejects non-positive sizes. Occupancy and
self-cell handling remain in `BuildingManager`.

The floating island world configures an adapter to check one island's allowed
tile area, including gaps and masks, as part of its guarded
layout switch. Existing saves remain grounded until the player confirms a
migration; see `Floating_Islands_Integration.md` for the implemented flow and
its validation limits.

`test_world_building_boundaries.gd` constructs off-tree synthetic objects and
has not been run. Static and parser checks do not establish real placement,
upgrades, touch behavior, rendering, or save safety.
