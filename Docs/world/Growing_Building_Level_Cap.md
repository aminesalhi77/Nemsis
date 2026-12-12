# Growing building level cap

Town Hall and Gold Mine already had ten level textures and footprint rules,
but their scenes inherited `Building.gd`'s default `max_level = 3`. This blocked
levels 4–10 and caused `apply_saved_state` to clamp a higher saved level to 3.
Both scenes now explicitly set `max_level = 10`; other building defaults remain
unchanged. Their existing progression remains 2×2 at levels 1–3, 3×3 at 4–7,
and 4×4 at 8–10. Growth still requires free space and existing oversized
footprints do not shrink. The change doesn't restore data already lost in a
previously overwritten save.

`test_growing_building_levels.gd` tests scene properties and high-level restore
without adding buildings to a tree. It was not run in Godot. Static checks do
not establish actual economy, upgrade timing, saves, art or layout behavior.
