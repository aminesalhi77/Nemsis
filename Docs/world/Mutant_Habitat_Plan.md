# Mutant habitats — implementation plan

## Approved direction

Seven gene-specific habitats (Pyro, Terra, Aqua, Mecha, Aether, Umbra and Prism), available from the Buildings store. A habitat accepts an owned mutant when any of its genes matches the habitat's gene. The approved square platform has a center pipe; show assigned mutants at separate corners and float the game's existing matching gene glyph with an animated matching glow. Animate the pipe light in code rather than relying on static artwork. Preserve the Town Hall and Gold Mine.

| Level | Footprint in active grid cells | Capacity |
| --- | --- | --- |
| 1 | 3×3 | 2 |
| 2 | 4×4 | 3 |
| 3 | 5×5 | 4 |

## Safety and integration work remaining

- `MutantHabitatRules.gd` and `MutantHabitatAssignments.gd` are isolated, non-mutating rule and copy-only assignment drafts. Neither store nor game currently uses them. The transaction draft rejects stale snapshots, malformed/duplicate habitat IDs, duplicate/missing assigned UIDs, incompatible genes and over-capacity records; it preserves other building fields on an accepted copied change. It does not write saves or address concurrent scene changes. The footprint is expressed in the active layout's cells. Existing buildings, mutants and saves are unchanged by these drafts.
- `Assets/Buildings/Habitats/` contains 21 provisional transparent cutouts from the selected concepts. Automatic cutouts are **not final**: some images have effects baked into the platform, and color-based extraction can cut details or retain fringe pixels. Produce game-ready assets with the beam separated before integration; verify against light and dark backgrounds. `verify_habitat_art_alpha.py` checks transparent borders and checksums, not semantic correctness.
- Seven isolated `*Habitat.tscn` prototypes reference the three level images and `MutantHabitatBuilding.gd`. They are not offered for purchase and have no assignment UI or persistence. Its sprite fitting and pipe placement are estimates, untested in the engine. Decide store prices, purchase limits and upgrade costs without presenting arbitrary values as agreed game design. Add shop entries only with working assignment, tested placement, and no free/unpurchasable default from a missing cost entry.
- Integrate footprint growth with the existing occupancy manager, including blocked upgrades, restore, movement and rotation. Test both floating-island grid versions and grounded saves. Do not move an existing building automatically.
- Persist four stable corner slots per habitat using owned mutant UIDs, not roster indexes. Validate identity, gene, capacity and duplicates across all habitats; do not overwrite invalid or unknown saved assignments. Ensure removal, fusion/consumption and breeding cannot leave stale references or silently destroy ownership. Account for save/load, simultaneous UI actions and scene transitions.
- Display actual mutant rigs at separate corners with appropriate depth ordering and scale; test all existing mutant variants, rotations and occupied footprints. Add a usable assign/remove interface.
- `HabitatGeneLight.gd` is an isolated visual-only prototype with the existing gene glyphs, a pulsing translucent beam, floating logo, matching halo and rising specks. It is **not attached to a scene**. Its colors are provisional and the glow is drawn geometry, not verified bloom. Align it to each level's pipe, set z-order relative to mutants, and validate legibility, clipping, colors and mobile performance in Godot before enabling it. The source concepts contain baked light, so the final platform art still needs that separated or retouched.
- Retire other building types from the store only after auditing quest, economy and progression dependencies. Do not delete or replace existing placed buildings in saved bases without an explicit, verified migration and user approval.
- Run engine, graphics and save/restore tests only with user permission, on disposable user data. `gdparse` and Python models are not Godot runtime verification.

## Concept files

Approved source concepts and provisional transparent previews are in the workspace's untracked `Concepts/` directory. They are not game assets and are not included in a commit. Do not indiscriminately stage that directory.
