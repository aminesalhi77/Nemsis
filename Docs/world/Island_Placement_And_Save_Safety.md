# Island placement groundwork (part 3)

The active grounded map and existing `BuildingManager` have not been changed.
`IslandPlacementPolicy.gd` is an isolated, non-mutating helper, not a complete
island placement system or migration. No island regions have been calibrated
or enabled: the selected artwork is clipped and contains a baked-in portal.

## Rules the helper provides

- Regions are non-overlapping positive `Rect2i` areas in grid coordinates.
- Every cell of a building footprint must lie inside one region; a footprint
  crossing an edge, a gap, or two neighboring regions is invalid. Apply the
  same rule to placement, moves **and upgrades** once integrated.
- The portal and bridges must be outside all buildable regions. Each actual
  region must be calibrated against repaired artwork and may require a more
  precise mask than rectangles; do not assume rectangular regions fit the art.
- A read-only audit takes serialized building records and reports missing or
  invalid footprint fields, footprints outside one island, and overlapping
  in-region footprints by record index. It does not relocate, delete, save,
  load or resolve records. Records outside regions are reported without
  checking them for overlap; they must be handled before any migration.

## Before activating the new world

1. Repair or replace the cropped source and separate/calibrate the original
   animated portal. Derive and review exact buildable tiles and camera bounds.
2. Inventory actual save formats, including legacy missing sizes, rotations and
   upgrade footprints. Resolve missing information from authoritative scenes;
   never guess a default and silently commit it.
3. Audit the entire save before writing anything. If any record cannot be
   placed without a conflict, keep the existing world and saved data intact;
   design and test an explicit recovery or player-approved relocation flow.
4. Hook the same policy into previews, placement, movement, cancellation,
   upgrades, camera limits and restore only after migration is safe. No saved
   building should disappear or be silently relocated.
5. Test on PC using copies of real saves, crowded bases, all building sizes and
   levels, placement, movement, upgrades, cancellation, reload, and camera.

`Scripts/tests/test_island_placement_policy.gd` is a manual Godot test and was
not run here. `verify_island_placement_policy.py` and `gdparse` are static
checks, not proof of engine typing, runtime behavior or art/grid alignment.
