# Building ground shadows (part 5)

Every scene in `Scenes/Buildings/` uses `Building.gd`. It creates a visual-only
`BuildingGroundShadow.gd` child behind its sprite, drawing three translucent
ellipses. It is sized and centered from the complete isometric grid footprint
and tile dimensions, not from a per-level artist-painted silhouette. The same
shared mechanism applies to each building and level; levels with identical
footprints get the same shadow size. Further art-specific tuning may be needed.

Changes to size after restore, upgrades, rotations or ghost placement refresh
the shadow. Shadows hide while positioning a ghost and reappear on placement
or cancellation. The shadow has no input, collision, save data, textures, or
per-frame update. Existing economy, grid occupancy and save format are intact.
The effect is active on the existing map as well as any future island map.

`test_building_ground_shadow.gd` is an isolated manual Godot geometry test;
static checks and `gdparse` do not establish in-engine appearance. PC review is
needed for every type/level, different footprints, rotation, ghost placement,
upgrades, restore, faction tint, depth order and visual fit to the terrain.
