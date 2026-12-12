# Smaller island buildings and finer grid

## Current branch status: fresh games only

Fresh games now default to `floating_islands_v2`, using the 2×-per-axis subdivided grids (16×16, 18×18, 14×14). Tile axes, WorldMap tile dimensions and sprite scale are halved relative to v1 so a new 2×2 building occupies a smaller physical area. The active 194-cell area becomes 776 finer cells; this increases the possible number of small footprints, but does **not** enlarge the island boundaries or prove a particular capacity. The shared island shader applies to both layouts. For v2, the building visual multiplier is 0.525 (half v1's new 1.05); the contact shadow uses half-sized tiles with the same 0.75 size ratio. Level 1–3 2×2, levels 4–7 3×3 and levels 8–10 4×4 remain in grid cells for new v2 buildings.

Existing `floating_islands_v1` saves still load on v1 with their original grid coordinates and footprints; grounded saves remain grounded. No existing island save is automatically converted. Grounded-to-island migration continues to target v1. V2 restore validation uses the actual v2 grid before placing buildings. No camera or portal coordinates changed. This has only static/model/parser validation, not Godot placement, save/reload, shader, touch, visual or performance testing. Back up saves before testing, use a disposable fresh game, and avoid using that v2 save with older builds that don't recognize v2.

## Earlier analysis


## Visual scale and lighting

Floating-island building sprites now use scale 1.05 instead of 1.4: 75% of their previous displayed dimensions (25% smaller). This is applied before the existing level/footprint scaling and affects new, restored, placed and ghost sprites. The grounded map retains 1.4. The floating-island contact-shadow radii use the same 0.75 ratio without changing their footprint anchor. Existing per-building materials and parent materials are still respected; the shared island shader changes sprite RGB only, with a slightly wider 0.92–1.075 vertical lighting range. This can improve integration but does not increase image resolution or add detail. Badges, alpha, tile occupancy, building level rules and serialized fields are unchanged.

## Earlier grid safety analysis

The v1 grids are 8×8, 9×9 and 7×7; v1 tile axes and saved cell coordinates remain unchanged. Making the actual tiles smaller by altering those axes in place would move existing saved buildings and changing footprints can create overlaps. More visible space is not automatically more buildable space. A finer grid needs a versioned layout, a complete mapping of existing building footprints and coordinates, overlap/bounds validation, explicit backup and migration review, rollback, and a strategy for old saves. The earlier backup failure has not been confirmed fixed. Do not silently enable it on real saves.

Static checks and GDScript parsing passed; Godot runtime, shader compilation, mobile performance, visual shadow alignment, saved restores and ghost appearance have not been tested. User PC review is required. No placement/saves or grids were changed in this visual-only step.

## Finer-grid draft and conversion limitations

`IslandFineGridDraft.gd` creates a separate 2× subdivision per axis and proposes copies of records. Each original cell becomes four; the existing 194 rectangular cells become 776 smaller cells covering the **same area**, not extra grass. Island global origins remain 0/20/40; multiplying a global coordinate directly would corrupt placement. The draft scales each island-local coordinate and footprint by 2, preserving existing buildings' physical occupied areas and bottom-tip anchor in the arithmetic model. It rejects invalid integer fields, out-of-bounds footprints, mismatched island IDs, overlapping occupancy and overlapping fine-grid namespaces. Unknown record fields are deep-copied. Optional allowed-cell whitelists are expanded to their children.

The refined layout is wired for fresh v2 games; the record-conversion draft is **not wired to saves** and is not a complete migration: it does not check scene resources or level validity, create backups, request approval, persist versions, apply records, test rollback, or handle upgrade logic and visual/shadow scaling for doubled saved footprints. In particular, `_apply_footprint_scale` currently interprets tile counts directly; activating the draft without changing that logic could enlarge buildings. Newly purchased building footprints and growth sizes also need a consistent fine-grid policy. More land beyond the existing rectangles needs separate art/edge and collision review. The pre-existing backup failure is still unverified. The Godot synthetic test has only been parsed, not run; the Python geometry model is not Godot execution or semantic placement validation.

## Extra island area: bounded offline exploration

`audit_island_fine_grid_expansion.py` samples a band one old tile wide beyond each current rectangle using the existing uncleaned 4096px candidate, the provisional alignment transform and a 25-point alpha/color grass proxy per half-size tile. Of those candidate cells, upper left had **111/144**, front **141/160**, and right **73/128** where every sample passed. No cells in that band had a low-alpha or out-of-image sample under this proxy. The three expanded geometric rectangles have zero pairwise area intersection in old-art coordinates. These are *diagnostic counts*, not approved building cells or extra capacity: sampling cannot distinguish all grass, walls, stone, bridges, shadows, cliffs, or occupancy, and does not test sprite extents or Godot hit testing.

Adding the entire band directly is unsafe. If encoded as larger rectangular grids, the expanded front island would be 22 fine tiles wide, exceeding the current 20-cell gap between island global namespaces, so a new non-overlapping namespace and explicit per-save conversion would be required. Existing saved positions must be mapped using island-local coordinates, not blindly multiplied global coordinates. The exploration changes no layout, game logic or save and was not reviewed visually in Godot. Actual additional buildable cells still need a conservative terrain boundary/whitelist and placement, overlap, upgrade and backup/rollback validation before activation.

## V2 positive-edge extension

The fresh-game v2 layout now adds **54 provisional fine cells** (18 upper-left, 29 front, 7 right), for 830 cells total, on the positive edges only. All prior v2 cell coordinates and allowed cells remain unchanged; old v1 saves are unaffected. Bounding rectangles expand by two fine cells on each positive axis, but the whitelist only enables the 54 generated cells, so omitted cells remain blocked. The expanded global ranges remain disjoint. The synthetic model finds 27 new 2×2, 16 new 3×3 and 11 new 4×4 *anchors*, not simultaneously usable capacity; they can overlap one another or other buildings.

`generate_fine_grid_extension.py` uses the selected cleaned art and the provisional old-to-concept transform, sampling 11×11 points over each candidate plus a quarter-cell buffer with an alpha/green-color heuristic. `verify_fine_grid_extension.py` regenerates and checks the mask, namespaces and anchor counts. This is not semantic terrain detection: walls, bridge, cliffs, sprite overhangs and visually misleading green areas may still be misclassified. Existing baseline cells also have known warnings. The boundary and actual placement still require PC review; later mask changes must preserve or migrate any v2 saves using these cells.

The footprint overlay now uses the actual tile height instead of the old fixed v1 offset, aligning its formula for both grid sizes. The adapter uses its previously validated private grid copy for pointer lookup to avoid revalidating every whitelist cell on every mouse movement; the public raw-layout helper still validates inputs. Static and model checks passed and scripts parsed; Godot shader/placement/restore/input/render and mobile performance are untested. Do not claim the additional area is visually safe until reviewed in game.

## Legacy footprint/growth compatibility preparation

The isolated conversion draft now tags each converted record with `fine_footprint_factor = 2` and refuses already-tagged input. A tagged v2 building reserves its doubled cell footprint, but normalizes that factor when scaling growing-building art and multiplies its future level footprint sizes by the factor. That preserves its physical reserved dimensions and correct growth relationship after a hypothetical conversion; the separately smaller v2 sprite scale still applies. Untagged fresh v2 buildings and all v1 buildings use factor 1. Factor metadata is serialized only when greater than 1 and restored only for v2. Island-save preflight rejects non-v2 tags, non-integer/unsupported factors and odd-sized tagged footprints.

These are preparatory guards, **not a live migration**. Nothing calls the draft to convert a real base, and the prior backup failure is still not confirmed fixed. No existing save was rewritten. Synthetic GDScript tests were parsed but not run; static and independent growth-model checks passed. Godot must still test v1/v2 save/reload, legacy upgrades at all size thresholds, sprite and shadow alignment, moves, and failure/rollback before any migration can be offered.

## Backup preparation for existing island bases

`SaveManager.create_island_migration_backup()` now accepts an explicit expected layout, allowing only `grounded` (the unchanged default for the existing migration) or `floating_islands_v1` (for a possible future finer-grid conversion). Unsupported or mismatched layouts fail before `save_game()`. The saved JSON is checked again for that expected layout and matching serialized building records. A v1 backup uses a separate `savegame_before_fine_grid_...json` filename; the existing grounded prefix remains `savegame_before_islands_...json`. Both require a primary save write, readable valid JSON, a new non-conflicting backup and exact byte-for-byte reread. As before, the ordinary primary/rotating backup may be written if a later check fails.

No caller initiates a v1-to-v2 migration yet. This change does not fix the previously observed backup error with certainty and has not been exercised against a filesystem or in Godot. Static/parser checks passed. A future migration must request explicit approval, guard a stale base, test successful and failed backup/write/restore paths with disposable data, and never overwrite the only good copy.

## Existing-base review guard (not offered in UI)

`IslandFineGridReview.gd` checks the old v1 records against scene, level, occupancy and boundary rules, creates a copy-only fine-grid draft, and preflights the resulting records against the expanded v2 grid. Confirmation of that *draft* requires explicit approval and rejects modified previews, layout changes, moves and other stale fields; only stored income and upgrade timers can refresh. This is isolated code, not a save migration, backup operation or player-facing prompt. No save is read or written by it. The synthetic review test is parsed but not run; static checks passed.

The UI offer and actual conversion remain deliberately unconnected: verified backup/write failure, rollback and scene-transition behavior have not been tested in Godot, and the previous backup error remains unexplained. Enabling migration without those checks risks real saves. Existing v1 saves therefore remain on v1; use a disposable fresh game to review v2 after backing up user data.
