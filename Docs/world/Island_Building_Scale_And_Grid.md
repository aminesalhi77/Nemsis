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
