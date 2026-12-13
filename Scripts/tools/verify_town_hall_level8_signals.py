#!/usr/bin/env python3
"""Level 8 image and structural checks only, not a Godot/visual test."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/TownHall.tscn').read_text()
code = (root/'Scripts/World/TownHallLevel8Signals.gd').read_text()
assert 'res://Scripts/World/TownHallLevel8Signals.gd' in scene
assert '[node name="Level8Signals" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 8' in code and 'not _building.is_ghost' in code
assert '_sprite.flip_h' in code and '_sprite.offset' in code
assert 'draw_texture(DISH, DISH_OFFSET)' in code and 'draw_arc(' in code
assert 'func _search_position(' in code and 'return 1.0' in code and 'return -1.0' in code
assert 'Vector2(width, 1.0)' in code and 'draw_circle(Vector2.ZERO' in code
block = code.split('const WINDOWS:',1)[1].split('var _elapsed',1)[0]
rects = [tuple(map(int,r)) for r in re.findall(r'Rect2\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)', block)]
assert len(rects) >= 20
art = np.array(Image.open(root/'Assets/Buildings/TownHallColonial/TownHall_Level_08.png').convert('RGBA')).astype(np.int16)
for x,y,w,h in rects:
    pix = art[y:y+h,x:x+w]
    r,g,b,a = (pix[:,:,i] for i in range(4))
    cyan = (g>135)&(b>120)&(g-r>20)&(b-r>10)&(a>220)
    assert cyan.mean() > .70, f'misaligned level 8 window {(x,y,w,h)} {cyan.mean():.2f}'
piece = Image.open(root/'Assets/Buildings/TownHallColonial/Effects/Level08_Dish.png').convert('RGBA')
assert piece.size == (88,104) and piece.getchannel('A').getextrema() == (0,255)
assert int(art[220,600,3]) == 0
assert int(art[145,650,3]) == 0, 'exterior static signal marks should be removed'
print('PASS: level 8 windows, dome glow, searching dish and signal wiring (static only).')
print('No Godot rendering, motion, clipping, fused signal details or visual quality was tested.')
