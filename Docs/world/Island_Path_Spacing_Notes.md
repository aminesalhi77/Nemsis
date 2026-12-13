# Placeable city paths and spacing — PC review

City Path is a player-placed decorative 1×1 grid cell in the DECOR shop, free for now. Place adjacent tiles to form roads; placement continues until canceled. A tile occupies its cell so buildings and other paths cannot be placed on it. The existing building record saves its location and permits moving it. Select a tile and choose Remove Path to free its cell; removal restores the tile in memory if saving fails. Paths do not give income/style bonuses. No paths are inserted automatically and no existing save coordinates or footprints change.

While placing buildings, green means valid with room, amber means valid but close to a non-path building, and red means invalid. Spacing is advisory to preserve tight bases and upgrades; the finer v2 grid uses two cells for the same distance. Paths are excluded from the nearby-building warning.

The cobblestone art was generated and keyed from a separate magenta source. The source requests tileability but the final edges are **not verified seamless**. Godot/PC review is needed for joins, grass match, cell alignment, depth, selection, continuous placement/cancel, removal, save/reload and performance on a large path network. Static tests are not engine tests. The shop price is provisional.
