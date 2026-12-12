#!/usr/bin/env python3
"""Independent arithmetic model and static checks; not a migration test."""
from pathlib import Path
import re
from build_zoom_alignment_review import LAYOUT, PATTERN

r = Path(__file__).resolve().parents[2]
source = (r / 'Scripts/World/IslandFineGridDraft.gd').read_text()
world = (r / 'Scripts/Managers/WorldMap.gd').read_text()
save = (r / 'Scripts/Managers/SaveManager.gd').read_text()
assert 'FineGridExpansion.extend(FineGridDraft.refine_layout(_island_grids))' in world
assert 'FineGridDraft.prepare(' not in world and 'IslandFineGridDraft' not in save
assert 'item.duplicate(true)' in source and 'islands.duplicate(true)' in source
assert 'overlapping_footprints' in source and 'island_id_mismatch' in source
assert 'old_adapter.footprint_fits' in source and 'new_adapter.footprint_fits' in source
rows = re.findall(PATTERN, LAYOUT.read_text())
assert len(rows) == 3
old_count = new_count = 0
regions = []
for row in rows:
    ident, gx, gy = row[0], int(row[1]), int(row[2])
    ox, oy, ax, ay, bx, by = map(float, row[3:9])
    w, h = map(int, row[-2:])
    old_count += w * h
    new_count += w * h * 4
    regions.append((gx, gy, gx + w * 2, gy + h * 2))
    for x in range(w):
        for y in range(h):
            # All corners and bottom-tip anchors remain identical after mapping.
            for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
                old = (ox + ax*(x+dx) + bx*(y+dy), oy + ay*(x+dx) + by*(y+dy))
                new = (ox + ax/2*(2*x+2*dx) + bx/2*(2*y+2*dy), oy + ay/2*(2*x+2*dx) + by/2*(2*y+2*dy))
                assert old == new, (ident, x, y)
for i, (x1, y1, x2, y2) in enumerate(regions):
    for a, b, c, d in regions[i+1:]:
        assert not (x1 < c and a < x2 and y1 < d and b < y2)
assert (old_count, new_count) == (194, 776)
print('PASS: base subdivision maps 194 old cells to 776 with disjoint IDs; conversion is not applied to saves (model only)')
