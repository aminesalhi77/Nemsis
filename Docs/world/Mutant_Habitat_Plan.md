# Mutant habitats — implementation plan

## Approved direction

Seven gene-specific habitats (Pyro, Terra, Aqua, Mecha, Aether, Umbra and Prism), available from the Buildings store. A habitat accepts an owned mutant when any of its genes matches the habitat's gene. The approved square platform has a center pipe; show assigned mutants at separate corners and float the game's existing matching gene glyph with an animated matching glow. Animate the pipe light in code rather than relying on static artwork. Preserve the Town Hall and Gold Mine.

| Level | Footprint in active grid cells | Capacity |
| --- | --- | --- |
| 1 | 3×3 | 2 |
| 2 | 4×4 | 3 |
| 3 | 5×5 | 4 |

## Current branch integration and review limits

- The Buildings store lists Town Hall, Gold Mine, Gold Vault, Larva Machine and seven gene habitats. Each habitat has level 1, 2 and 3 purchase choices, provisionally priced at **300 / 600 / 1,200 gold**. Other supported store buildings are sold at level 1 and upgraded on the map. Habitat placement starts with the chosen footprint, texture and capacity; habitats of any gene share one Town Hall-dependent total limit. Stored legacy habitat items are level 1 only. Purchase is settled only after a valid placement; cancelling or invalid placement is free. Directly purchased higher levels use the same subsequent upgrade-cost progression, without retroactive upgrade timers. Town Hall purchase requirements use the existing building system.
- Each habitat scene has three level textures and the existing building manager's checked footprint expansion. Four corner slots are serialized as owned instance UIDs. The building panel selects matching genes and assigns/removes slots through the copy-only rules. Roster feeding, merging and splicing check for assigned UIDs first. Unknown or damaged habitat metadata is retained rather than silently repaired. Assignment calls the existing save manager; that manager's primary/backup writes are not atomic and have not been tested here.
- Registered mutants are displayed with their existing idle rigs. Unknown identities are not impersonated; they currently have no habitat visual. Their master rectangles are budgeted to at most 55% of the habitat's height and 28% of its width; the floating glyph is raised above the rear-corner size budget. `verify_habitat_display_geometry.py` checks those budgets across 16 authored rigs and both island cell sizes, not animated bounds or rendering. The four corner positions, rig scale and depth ordering remain approximations. The gene light effect uses the game's glyphs, a procedural beam, bobbing and colored halo; its placement and colors need visual review.
- The 21 art assets have transparent borders, but automatic cutouts are **not final**: the concepts contain baked light and the process can cut details or retain fringe pixels. `verify_habitat_art_alpha.py` checks alpha borders and checksums, not semantic background removal. Dynamic effects have not been cleanly separated from the artwork.
- **Not runtime-verified:** GDScript parsing and static checks do not prove Godot semantic types, asset import, store/placement interactions, layout on mobile, visuals, performance, upgrades, assignment, save/reload or handling of corrupted data. Preserve the user's no-Godot constraint. Before using this branch with a real game, back up the entire user-data directory; only with permission test a disposable save, all levels/genes and failure paths on target platforms.
- The historical quest chain can still use roster merge for its merge/splice step; old building instances and their existing scene files were not removed. Visual quality, future gene data, upgrade costs and economy balance need review. Never silently delete existing placed buildings.

## Concept files

Approved source concepts and provisional transparent previews are in the workspace's untracked `Concepts/` directory. They are not game assets and are not included in a commit. Do not indiscriminately stage that directory.

## Direct-purchase test plan

Godot has not been run. On a disposable save verify all three purchase levels, seven gene artworks, 3×3/4×4/5×5 placement previews, 2/3/4 capacity, prices, invalid and cancelled placement, insufficient funds, one-per-gene behavior, stored level-1 items, map upgrade, save/reload, grid rotation, and UI layout. High-level direct purchases do not require the Town Hall itself to have reached that level; existing Town Hall gating applies to later upgrades. Prices are provisional.

## Multiple habitats: identity foundation

New habitat instances use independently generated random 128-bit IDs serialized with each building; moving the building does not change its ID. Existing valid gene-based IDs remain unchanged. The assignment snapshot still rejects duplicate IDs and duplicate mutant assignments, and malformed metadata remains read-only. The shop now permits multiple habitats of any gene up to the shared Town Hall limit. Random generation failure or a collision blocks a shop purchase before payment; assignment validation also rejects duplicate IDs.

A GDScript fixture includes two Pyro habitats with separate assignments and duplicate-ID rejection, but has not been run in Godot. The Python check verifies source wiring and models the ID format only. Engine behavior, cryptographic generation, placement, saving and reloading require disposable-save testing by the user.

## Provisional construction caps

At Town Hall levels 1 through 10, shared habitat caps are 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 12; Gold Mine caps are 1 / 2 / 2 / 3 / 3 / 4 / 4 / 5 / 5 / 6; Gold Vault caps are 1 / 1 / 2 / 2 / 2 / 3 / 3 / 3 / 4 / 4. Town Hall and other singleton shop buildings retain one. Existing above-cap buildings are not removed. Card selection and final settlement both recheck the current count, and occupied/invalid footprints cannot settle payment. The older three-level limits table remains for legacy callers; these are the shop construction limits. The breeder is not yet implemented.

These paths have only static/model checks; verify multiple same-gene purchases and assignments, limits at every level, preexisting over-cap worlds, cancelling/invalid placement, inventory, save/reload and mobile card layout in Godot on a disposable save.
