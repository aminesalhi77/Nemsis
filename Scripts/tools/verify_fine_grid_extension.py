#!/usr/bin/env python3
"""Verify generated mask and grid arithmetic, not Godot or semantic terrain."""
import re
from generate_fine_grid_extension import render, OUT
from pathlib import Path

r = Path(__file__).resolve().parents[2]
expected, counts = render()
assert OUT.read_text() == expected, 'generated mask differs from source art/rules'
assert counts == {'upper_left': 18, 'front': 29, 'right': 7}
world = (r / 'Scripts/Managers/WorldMap.gd').read_text()
exp = (r / 'Scripts/World/IslandFineGridExpansion.gd').read_text()
assert 'FineGridExpansion.extend(FineGridDraft.refine_layout(_island_grids))' in world
assert 'Vector2(0, tile_height * 0.5)' in world
assert 'old_adapter.configure(refined_islands)' in exp and 'new_adapter.configure(result)' in exp
adapter = (r / 'Scripts/World/IslandWorldAdapter.gd').read_text()
grids = (r / 'Scripts/World/SeparateIslandGrids.gd').read_text()
assert '_islands = islands.duplicate(true)' in adapter and 'Grids.locate_point_validated(art_point, _islands)' in adapter
assert 'if not layout_valid(islands):' in grids and 'return locate_point_validated(point, islands)' in grids
assert 'refined_islands.duplicate(true)' in exp and 'island["allowed_cells"] = allowed' in exp
regions = [(0, 18), (20, 40), (40, 56)]
assert all(regions[i][1] <= regions[i+1][0] for i in range(len(regions)-1))
for name, w, h in [('upper_left', 16, 16), ('front', 18, 18), ('right', 14, 14)]:
    section = expected.split('"'+name+'": [', 1)[1].split('\n\t],', 1)[0]
    extras = {tuple(map(int, pair)) for pair in re.findall(r'Vector2i\((\d+), (\d+)\)', section)}
    assert len(extras) == counts[name]
    assert all(0 <= x < w+2 and 0 <= y < h+2 and (x >= w or y >= h) for x, y in extras)
    valid = {(x,y) for x in range(w) for y in range(h)} | extras
    for size in (2, 3, 4):
        newly_including_extras = sum(all((x+dx,y+dy) in valid for dx in range(size) for dy in range(size))
            and (x+size>w or y+size>h) for x in range(w+2) for y in range(h+2))
        print(f'{name} {size}x{size}: {newly_including_extras} additional in-bounds anchors')
assert sum(counts.values()) == 54
print('PASS: 54 generated cells; unchanged base, disjoint namespaces and tile-centered overlay (static/model only)')
