#!/usr/bin/env python3
"""Check source wiring and panel geometry; not an animation or Godot test."""
from pathlib import Path
import re
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
s = (root / 'Scripts/World/BreederScreenActivity.gd').read_text()
scene = (root / 'Scenes/Buildings/Breeder.tscn').read_text()
assert 'SCREEN_POLYGONS.has(_building.current_level)' in s
assert 'not _building.is_ghost' in s and '_sprite.flip_h' in s
assert '_sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5' in s
assert '0.05' in s and 'queue_redraw()' in s
assert 'GameManager' not in s and 'SaveManager' not in s
assert 'parent="Sprite2D"' in scene and 'BreederScreenActivity.gd' in scene
points = re.findall(r'Vector2\((\d+), (\d+)\)', s)
assert len(points) == 16, len(points)
for idx, level in enumerate((1, 2, 3, 3)):
    a = np.asarray(Image.open(root / f'Assets/Buildings/Breeder/Breeder_Level_{level:02}.png').convert('RGBA'))
    quad = [(int(x), int(y)) for x,y in points[idx*4:idx*4+4]]
    assert all(0 <= x < a.shape[1] and 0 <= y < a.shape[0] and a[y,x,3] > 200 for x,y in quad)
    cx = sum(x for x,y in quad)//4
    cy = sum(y for x,y in quad)//4
    assert a[cy,cx,3] > 200 and int(a[cy,cx,:3].mean()) < 120, (level, a[cy,cx])
print('PASS: screen overlay source wiring and approximate dark-panel geometry (offline only).')
