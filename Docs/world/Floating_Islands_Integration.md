# Floating island world integration

Fresh games start on the floating islands. The grounded world is the default for old saves. After the base restores, an
opt-in dialog proposes moving every building to named islands and local tiles.
The player may cancel. Before switching, the code checks scene availability,
levels, old footprint overlap, island capacity and current snapshot; it then
creates a verified separate `savegame_before_islands_<timestamp>.json` backup.
It allows gold storage and upgrade timers to advance while the dialog is open,
but rechecks all other details and proposed destinations. It blocks saves during
the in-memory scene transition, and
attempts to write the new layout. If that write fails, it restores the old
in-memory base and retains the separate backup. Migration is not silently
performed. A first-fit failure keeps the old world; it does not prove another
packing is impossible. Legacy records missing required footprint data are not
guessed. If an island save fails preflight on load, saving is paused instead
of knowingly overwriting the saved snapshot with a partially restored base.

`world_layout` is stored alongside the existing save data. Old saves without it
remain grounded. Island building records still use the existing `grid_x` and
`grid_y` fields, in disjoint global coordinate ranges. Existing placement,
collision and expansion use the same building manager with island boundary and
coordinate mapping. No new island-specific identity is required after load.
The grid is shown while placing or moving, and hidden in normal mode. Full
4×4 footprints must fit one island, and other occupied cells block them.

The island world uses the upscaled art candidate, separate space plate,
blinking stars, moving ship, procedural engine flame and the original animated
portal texture/shader. The current provisional grids have 64, 81 and 49 tiles (194 total); the additional front-island cells require PC visual verification.
Saving is also deferred while an existing building is being moved, because
it is temporarily a ghost and would otherwise be omitted from the snapshot.
An independent packing model fits one of every currently listed building with
Town Hall and Gold Mine at 4×4; this is not a guarantee for every saved base or
future upgrade arrangement. Old obstacles remain archived as before.

## Validation and recovery limitations

No Godot engine run, screenshot, real save migration or gameplay profiling was
performed. `test_floating_island_migration.gd` is a manual, synthetic test;
static checks do not prove import, rendering, touch/camera behavior, modal
interaction, write failures or save recovery. The art is super-resolved from
1244×864, not native HD, and portal alignment, alpha edges, shadows, grid
boundaries, ship flame and frame rate need visual review on PC later. Keep a
copy of any real save before testing. Backups are under Godot's `user://` path.
No code can restore data already lost before a backup was created.
