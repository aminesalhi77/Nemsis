# Smaller island buildings and future finer grid

## Visual scale and lighting

Floating-island building sprites now use scale 1.05 instead of 1.4: 75% of their previous displayed dimensions (25% smaller). This is applied before the existing level/footprint scaling and affects new, restored, placed and ghost sprites. The grounded map retains 1.4. The floating-island contact-shadow radii use the same 0.75 ratio without changing their footprint anchor. Existing per-building materials and parent materials are still respected; the shared island shader changes sprite RGB only, with a slightly wider 0.92–1.075 vertical lighting range. This can improve integration but does not increase image resolution or add detail. Badges, alpha, tile occupancy, building level rules and serialized fields are unchanged.

## Grid sizing is not done yet

The current grids are 8×8, 9×9 and 7×7; tile axes and saved cell coordinates are unchanged. Making the actual tiles smaller by altering those axes in place would move existing saved buildings and changing footprints can create overlaps. More visible space is not automatically more buildable space. A finer grid needs a versioned layout, a complete mapping of existing building footprints and coordinates, overlap/bounds validation, explicit backup and migration review, rollback, and a strategy for old saves. The earlier backup failure has not been confirmed fixed. Do not silently enable it on real saves.

Static checks and GDScript parsing passed; Godot runtime, shader compilation, mobile performance, visual shadow alignment, saved restores and ghost appearance have not been tested. User PC review is required. No placement/saves or grids were changed in this visual-only step.
