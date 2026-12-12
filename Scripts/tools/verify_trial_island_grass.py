#!/usr/bin/env python3
"""Offline sampled trial-grid/art check, not proof of playable tile boundaries."""
from pathlib import Path
from PIL import Image
import re

root = Path(__file__).resolve().parents[2]
script = (root / 'Scripts/World/FloatingIslandLayout.gd').read_text()
pattern = re.compile(r'\{"id": "([^"]+)", "global_origin": Vector2i\(-?\d+, -?\d+\), "origin": Vector2\(([\d.]+), ([\d.]+)\), "axis_x": Vector2\(([\d.-]+), ([\d.-]+)\), "axis_y": Vector2\(([\d.-]+), ([\d.-]+)\), "size": Vector2i\((\d+), (\d+)\)\}')
grids = pattern.findall(script)
assert len(grids) == 3, 'prototype grid definitions changed; update audit'
source = Image.open(root / 'Assets/Environment/Source/FloatingIslands/Islands_Uncropped_Candidate.png').convert('RGB')
keyed = Image.open(root / 'Assets/Environment/FloatingIslands/Islands_Uncropped_Candidate.png').convert('RGBA')
assert source.size == keyed.size
for ident, ox, oy, ax, ay, bx, by, nx, ny in grids:
    ox, oy, ax, ay, bx, by = map(float, (ox, oy, ax, ay, bx, by))
    for x in range(int(nx)):
        for y in range(int(ny)):
            for u in (0.1, 0.3, 0.5, 0.7, 0.9):
                for v in (0.1, 0.3, 0.5, 0.7, 0.9):
                    px = round(ox + ax * (x + u) + bx * (y + v))
                    py = round(oy + ay * (x + u) + by * (y + v))
                    assert 0 <= px < source.width and 0 <= py < source.height
                    red, green, blue = source.getpixel((px, py))
                    assert green > red * 1.07 and green > blue * 1.2, (ident, x, y, px, py)
                    assert keyed.getpixel((px, py))[3] == 255, (ident, x, y, 'transparent')
    print(f'{ident}: {int(nx) * int(ny)} provisional tiles sampled at 25 interior points')
print('PASS: trial tiles sampled over opaque green-toned artwork; visual alignment still requires PC review')
