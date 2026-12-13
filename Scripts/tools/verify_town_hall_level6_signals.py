#!/usr/bin/env python3
"""Structural and image checks; not a Godot runtime or visual test."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/TownHall.tscn').read_text()
code = (root/'Scripts/World/TownHallLevel6Signals.gd').read_text()
assert 'res://Scripts/World/TownHallLevel6Signals.gd' in scene
assert '[node name="Level6Signals" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 6' in code and 'not _building.is_ghost' in code
assert '_sprite.flip_h' in code and '_sprite.offset' in code
assert 'draw_texture(DISH, DISH_OFFSET)' in code and 'draw_arc(' in code
assert 'func _search_position(' in code and 'return 1.0' in code and 'return -1.0' in code
assert 'Vector2(width, 1.0)' in code and 'draw_colored_polygon(DISPLAY' in code
block = code.split('const WINDOWS:',1)[1].split('const DISPLAY:',1)[0]
rects = [tuple(map(int,r)) for r in re.findall(r'Rect2\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)', block)]
assert len(rects) >= 20
art = np.array(Image.open(root/'Assets/Buildings/TownHallColonial/TownHall_Level_06.png').convert('RGBA')).astype(np.int16)
for x,y,w,h in rects:
    pix = art[y:y+h,x:x+w]
    r,g,b,a = (pix[:,:,i] for i in range(4))
    cyan = (g>135)&(b>130)&(g-r>25)&(b-r>15)&(a>220)
    assert cyan.mean() > .70, f'misaligned level 6 window {(x,y,w,h)} {cyan.mean():.2f}'
piece = Image.open(root/'Assets/Buildings/TownHallColonial/Effects/Level06_Dish.png').convert('RGBA')
assert piece.size == (76,98) and piece.getchannel('A').getextrema() == (0,255)
print('PASS: level 6 window masks, separate dish, searching, signal and rotation guards (static only).')
print('Godot rendering, dish backing, pivot, display blending and signal visibility remain untested.')
