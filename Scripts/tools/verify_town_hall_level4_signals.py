#!/usr/bin/env python3
"""Level 4 static and alpha checks, not a Godot/animation visual test."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/TownHall.tscn').read_text()
code = (root/'Scripts/World/TownHallLevel4Signals.gd').read_text()
assert 'res://Scripts/World/TownHallLevel4Signals.gd' in scene
assert '[node name="Level4Signals" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 4' in code and 'not _building.is_ghost' in code
assert '_sprite.flip_h' in code and '_sprite.offset' in code
assert 'draw_texture(DISH, DISH_OFFSET)' in code and 'draw_arc(' in code
block = code.split('const WINDOWS:',1)[1].split('var _elapsed',1)[0]
rectangles = [tuple(map(int,r)) for r in re.findall(r'Rect2\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)',block)]
assert len(rectangles) >= 30
art = np.array(Image.open(root/'Assets/Buildings/TownHallColonial/TownHall_Level_04.png').convert('RGBA')).astype(np.int16)
for x,y,w,h in rectangles:
    pix = art[y:y+h,x:x+w]
    warm = (pix[:,:,0] > 150) & (pix[:,:,0]-pix[:,:,2] > 45) & (pix[:,:,3] > 220)
    assert warm.mean() > .70, f'misaligned level 4 window {(x,y,w,h)}, {warm.mean():.2f}'
piece = Image.open(root/'Assets/Buildings/TownHallColonial/Effects/Level04_Dish.png').convert('RGBA')
assert piece.size == (73,85) and piece.getchannel('A').getextrema() == (0,255)
print('PASS: level 4 window masks, separate dish, signal wiring and rotation guards (static only).')
print('Dish inpainting, pivot, moving signal, rendering and visual quality require Godot review.')
