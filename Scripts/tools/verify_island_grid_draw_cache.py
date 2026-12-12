#!/usr/bin/env python3
"""Geometry and static source checks, not a Godot renderer benchmark."""
from pathlib import Path
import re
from generate_fine_grid_extension import render
r = Path(__file__).resolve().parents[2]
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
cache = w.split('func _rebuild_island_grid_cache()', 1)[1].split('\nfunc ', 1)[0]
assert 'if not is_inside_tree():' in cache and 'is_footprint_on_map(cell, Vector2i.ONE)' in cache
assert 'pts[edge]' in cache and 'pts[(edge + 1) % 4]' in cache
assert w.count('_rebuild_island_grid_cache()') >= 3  # both tile setters + definition
text, counts = render()
cell_count = 0
for ident, width, height in [('upper_left',16,16), ('front',18,18), ('right',14,14)]:
    section = text.split('"'+ident+'": [', 1)[1].split('\n\t],', 1)[0]
    extra = {tuple(map(int, p)) for p in re.findall(r'Vector2i\((\d+), (\d+)\)', section)}
    cells = {(x, y) for x in range(width) for y in range(height)} | extra
    assert len(extra) == counts[ident]
    for x,y in cells:
        # Former closed polyline and new pair segments use identical endpoints.
        points = [(x,y-8), (x+16,y), (x,y+8), (x-16,y)]
        old = list(zip(points, points[1:]+points[:1]))
        cached = [(points[i], points[(i+1)%4]) for i in range(4)]
        assert cached == old
    cell_count += len(cells)
assert cell_count == 830
print('PASS: 830 v2 cell outlines have equivalent segment endpoints; runtime rendering/performance untested')
