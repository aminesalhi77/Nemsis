#!/usr/bin/env python3
"""Level 7 image and structural checks only; not a runtime/visual test."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
import cv2
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/TownHall.tscn').read_text()
code = (root/'Scripts/World/TownHallLevel7Signals.gd').read_text()
assert 'res://Scripts/World/TownHallLevel7Signals.gd' in scene
assert '[node name="Level7Signals" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 7' in code and 'not _building.is_ghost' in code
assert '_sprite.flip_h' in code and '_sprite.offset' in code
assert 'draw_texture(DISH, DISH_OFFSET)' in code and 'draw_arc(' in code
assert 'func _search_position(' in code and 'return 1.0' in code and 'return -1.0' in code
assert 'Vector2(width, 1.0)' in code and 'draw_colored_polygon(SCREENS[i]' in code
art = np.array(Image.open(root/'Assets/Buildings/TownHallColonial/TownHall_Level_07.png').convert('RGBA')).astype(np.int16)
block = code.split('const WINDOWS:',1)[1].split('const SCREENS:',1)[0]
rects = [tuple(map(int,r)) for r in re.findall(r'Rect2\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)', block)]
assert len(rects) >= 20
for x,y,w,h in rects:
    pix = art[y:y+h,x:x+w]
    r,g,b,a = (pix[:,:,i] for i in range(4))
    cyan = (g>140)&(b>135)&(g-r>25)&(b-r>15)&(a>220)
    assert cyan.mean() > .70, f'misaligned level 7 window {(x,y,w,h)} {cyan.mean():.2f}'
block = code.split('const SCREENS:',1)[1].split('var _elapsed',1)[0]
polygons = re.findall(r'PackedVector2Array\(\[(.*?)\]\)', block)
assert len(polygons) == 3
for poly in polygons:
    pts = np.array([(int(x),int(y)) for x,y in re.findall(r'Vector2\((\d+),\s*(\d+)\)', poly)],dtype=np.int32)
    mask = np.zeros(art.shape[:2], dtype=np.uint8); cv2.fillPoly(mask,[pts],255)
    pix = art[mask>0]; r,g,b,a = (pix[:,i] for i in range(4))
    assert ((g>140)&(b>135)&(g-r>25)&(b-r>15)&(a>220)).mean() > .80
piece = Image.open(root/'Assets/Buildings/TownHallColonial/Effects/Level07_Dish.png').convert('RGBA')
assert piece.size == (82,101) and piece.getchannel('A').getextrema() == (0,255)
assert int(art[260,960,3]) == 0
print('PASS: level 7 windows, screens, separate dish and search wiring (static only).')
print('No engine rendering, timing, dish alignment or repaired background quality was tested.')
