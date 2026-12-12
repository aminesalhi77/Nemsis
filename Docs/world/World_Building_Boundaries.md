# Shared building-placement boundary hook

`WorldMap.is_footprint_on_map` is now the common boundary check used by new
placement, movement, expanding buildings, and obstacle registration. With its
island adapter unset (the current playable configuration), it checks the same
existing `map_radius` square and rejects non-positive sizes. Occupancy and
self-cell handling remain in `BuildingManager`.

A future island integration can supply a fully configured adapter to make the
same calls check one island's allowed tile area, including gaps and masks. No
production code sets the adapter yet: the current map, coordinate conversion,
rendering, camera and saved world are unchanged. Setting this variable alone is
not enough to activate the feature safely, since screen/world coordinate mapping,
grid drawing and save transition are not integrated.

`test_world_building_boundaries.gd` constructs off-tree synthetic objects and
has not been run. Static and parser checks do not establish real placement,
upgrades, touch behavior, rendering, or save safety.
