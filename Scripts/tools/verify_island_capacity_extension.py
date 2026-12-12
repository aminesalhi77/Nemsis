#!/usr/bin/env python3
"""Offline invariant and sampled grass checks, not Godot or visual proof."""
from pathlib import Path
import re
from PIL import Image
root = Path(__file__).resolve().parents[2]
layout = (root / 'Scripts/World/FloatingIslandLayout.gd').read_text()
pat = r'\{"id": "([^"]+)", "global_origin": Vector2i\((\d+), (\d+)\), "origin": Vector2\((\d+), (\d+)\), "axis_x": Vector2\((-?\d+), (-?\d+)\), "axis_y": Vector2\((-?\d+), (-?\d+)\), "size": Vector2i\((\d+), (\d+)\)\}'
rows = re.findall(pat, layout)
assert len(rows) == 3
old = {'upper_left': (0, 0, 369, 125, 18, 9, -18, 9, 8, 8),
       'front': (20, 0, 595, 378, 18, 9, -18, 9, 8, 8),
       'right': (40, 0, 898, 285, 18, 9, -18, 9, 7, 7)}
new = {'upper_left': (8, 8), 'front': (9, 9), 'right': (7, 7)}
source = Image.open(root / 'Assets/Environment/Source/FloatingIslands/Islands_Uncropped_Candidate.png').convert('RGB')
keyed = Image.open(root / 'Assets/Environment/FloatingIslands/Islands_Uncropped_Candidate.png').convert('RGBA')
global_cells = set()
projected_centers = set()
extra = 0
for ident, *values in rows:
    gx, gy, ox, oy, ax, ay, bx, by, nx, ny = map(int, values)
    baseline = old[ident]
    assert (gx, gy, ox, oy, ax, ay, bx, by) == baseline[:8]
    assert (nx, ny) == new[ident] and nx >= baseline[8] and ny >= baseline[9]
    # Existing local cell -> global coordinate and art center remain invariant.
    for x in range(nx):
        for y in range(ny):
            g = (gx + x, gy + y)
            center = (ox + ax * (x + .5) + bx * (y + .5), oy + ay * (x + .5) + by * (y + .5))
            assert g not in global_cells and center not in projected_centers
            global_cells.add(g); projected_centers.add(center)
            if x < baseline[8] and y < baseline[9]:
                assert (g[0] - gx, g[1] - gy) == (x, y)
                continue
            extra += 1
            # Sample all new tiles including a 10% buffer beyond the diamond.
            for u in (-.1, 0, .25, .5, .75, 1, 1.1):
                for v in (-.1, 0, .25, .5, .75, 1, 1.1):
                    px = round(ox + ax * (x + u) + bx * (y + v))
                    py = round(oy + ay * (x + u) + by * (y + v))
                    r, g, b = source.getpixel((px, py))
                    assert g > r * 1.07 and g > b * 1.2 and keyed.getpixel((px, py))[3] == 255, (ident, x, y, px, py)
    # At least one 4x4 remains possible at the newly extended edge.
    assert nx >= 4 and ny >= 4
assert extra == 17 and len(global_cells) == 194
print('PASS: unchanged old anchors/axes, disjoint IDs, 17 new cells sampled with buffer (model only)')
