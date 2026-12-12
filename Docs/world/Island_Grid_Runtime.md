# Island occupancy runtime

`IslandGridRuntime.gd` maintains an in-memory mapping of caller-supplied IDs to
island-local footprints and occupied cells. It validates an entire destination
before changing anything. Moves and upgrades may overlap their own old cells,
but not another entry. Failed moves or expansions leave all existing cells
unchanged. An accepted move replaces the old occupancy; snapshots are copies.
The runtime respects per-island allowed-cell masks through `SeparateIslandGrids`.

The isolated prototype's colored markers now use this runtime. They remain
transient; they are not actual buildings and cannot affect the player save.
The real `BuildingManager` is not connected yet. Integrating it still requires
actual building IDs, save migration/approval, real grid calibration, input,
upgrade and cancellation flows, performance checks, and in-engine testing.

`test_island_grid_runtime.gd` is a manual Godot test for placement, collision,
move, expansion, removal and snapshots. It was not run; static tests and
`gdparse` cannot establish engine behavior or guarantee save safety.
