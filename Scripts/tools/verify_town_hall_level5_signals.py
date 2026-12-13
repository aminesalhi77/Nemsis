#!/usr/bin/env python3
"""Structural and image checks only; not a Godot rendering or visual test."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/TownHall.tscn').read_text()
code = (root/'Scripts/World/TownHallLevel5Signals.gd').read_text()
assert 'res://Scripts/World/TownHallLevel5Signals.gd' in scene
assert '[node name="Level5Signals" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 5' in code and 'not _building.is_ghost' in code
assert '_sprite.flip_h' in code and '_sprite.offset' in code
assert 'draw_texture(DISH, DISH_OFFSET)' in code and 'draw_arc(' in code
assert 'func _search_position(' in code and 'return 1.0' in code and 'return -1.0' in code
assert 'Vector2(width, 1.0)' in code and 'smoothstep(0.0, 4.0, phase)' in code
block = code.split('const WINDOWS:',1)[1].split('var _elapsed',1)[0]
rects = [tuple(map(int,r)) for r in re.findall(r'Rect2\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)', block)]
assert len(rects) >= 20
art = np.array(Image.open(root/'Assets/Buildings/TownHallColonial/TownHall_Level_05.png').convert('RGBA')).astype(np.int16)
for x,y,w,h in rects:
    pix = art[y:y+h,x:x+w]
    r,g,b,a = (pix[:,:,i] for i in range(4))
    cyan = (g>145)&(b>140)&(g-r>35)&(b-r>25)&(a>220)
    assert cyan.mean() > .70, f'misaligned level 5 window {(x,y,w,h)} {cyan.mean():.2f}'
piece = Image.open(root/'Assets/Buildings/TownHallColonial/Effects/Level05_Dish.png').convert('RGBA')
assert piece.size == (47,58) and piece.getchannel('A').getextrema() == (0,255)
assert int(art[461, 860, 3]) == 0, 'dish plate should not remain in sky behind its movable sprite'
print('PASS: level 5 cyan windows, separate dish, search pauses, signals and rotation guards (static only).')
print('Godot rendering, dish depth, repaired roof, motion, timing and visual quality remain untested.')
