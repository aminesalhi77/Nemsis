# Smaller island buildings and future finer grid

## Visual scale and lighting

Floating-island building sprites now use scale 1.05 instead of 1.4: 75% of their previous displayed dimensions (25% smaller). This is applied before the existing level/footprint scaling and affects new, restored, placed and ghost sprites. The grounded map retains 1.4. The floating-island contact-shadow radii use the same 0.75 ratio without changing their footprint anchor. Existing per-building materials and parent materials are still respected; the shared island shader changes sprite RGB only, with a slightly wider 0.92–1.075 vertical lighting range. This can improve integration but does not increase image resolution or add detail. Badges, alpha, tile occupancy, building level rules and serialized fields are unchanged.

## Grid sizing is not done yet

The current grids are 8×8, 9×9 and 7×7; tile axes and saved cell coordinates are unchanged. Making the actual tiles smaller by altering those axes in place would move existing saved buildings and changing footprints can create overlaps. More visible space is not automatically more buildable space. A finer grid needs a versioned layout, a complete mapping of existing building footprints and coordinates, overlap/bounds validation, explicit backup and migration review, rollback, and a strategy for old saves. The earlier backup failure has not been confirmed fixed. Do not silently enable it on real saves.

Static checks and GDScript parsing passed; Godot runtime, shader compilation, mobile performance, visual shadow alignment, saved restores and ghost appearance have not been tested. User PC review is required. No placement/saves or grids were changed in this visual-only step.

## Finer-grid draft (not live)

`IslandFineGridDraft.gd` creates a separate 2× subdivision per axis and proposes copies of records. Each original cell becomes four; the existing 194 rectangular cells become 776 smaller cells covering the **same area**, not extra grass. Island global origins remain 0/20/40; multiplying a global coordinate directly would corrupt placement. The draft scales each island-local coordinate and footprint by 2, preserving existing buildings' physical occupied areas and bottom-tip anchor in the arithmetic model. It rejects invalid integer fields, out-of-bounds footprints, mismatched island IDs, overlapping occupancy and overlapping fine-grid namespaces. Unknown record fields are deep-copied. Optional allowed-cell whitelists are expanded to their children.

This draft is **not wired to gameplay or saves** and is not a complete migration: it does not check scene resources or level validity, create backups, request approval, persist versions, apply records, test rollback, or handle upgrade logic and visual/shadow scaling for doubled saved footprints. In particular, `_apply_footprint_scale` currently interprets tile counts directly; activating the draft without changing that logic could enlarge buildings. Newly purchased building footprints and growth sizes also need a consistent fine-grid policy. More land beyond the existing rectangles needs separate art/edge and collision review. The pre-existing backup failure is still unverified. The Godot synthetic test has only been parsed, not run; the Python geometry model is not Godot execution or semantic placement validation.
