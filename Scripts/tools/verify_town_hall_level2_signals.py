#!/usr/bin/env python3
"""Structural/image checks only; not a Godot execution or visual approval."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
import cv2
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/TownHall.tscn').read_text()
code = (root/'Scripts/World/TownHallLevel2Signals.gd').read_text()
assert 'res://Scripts/World/TownHallLevel2Signals.gd' in scene
assert '[node name="Level2Signals" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 2' in code and 'not _building.is_ghost' in code
assert '_sprite.flip_h' in code and '_sprite.offset' in code
assert 'draw_texture(DISH, DISH_OFFSET)' in code and 'draw_arc(' in code
block = code.split('const WINDOWS:',1)[1].split('const PERIODS:',1)[0]
polygons = re.findall(r'PackedVector2Array\(\[(.*?)\]\)', block)
assert len(polygons) == 8
art = np.array(Image.open(root/'Assets/Buildings/TownHallColonial/TownHall_Level_02.png').convert('RGBA'))
for poly in polygons:
    pts = np.array([(int(x),int(y)) for x,y in re.findall(r'Vector2\((\d+),\s*(\d+)\)',poly)],dtype=np.int32)
    assert len(pts) == 4
    mask = np.zeros(art.shape[:2],dtype=np.uint8)
    cv2.fillPoly(mask,[pts],255)
    pix = art[mask > 0].astype(np.int16)
    warm = (pix[:,0] > 150) & (pix[:,0] - pix[:,2] > 45) & (pix[:,3] > 220)
    assert warm.mean() > .65, f'misaligned level 2 window {pts.tolist()} {warm.mean():.2f}'
piece = Image.open(root/'Assets/Buildings/TownHallColonial/Effects/Level02_Dish.png').convert('RGBA')
assert piece.size == (64,80) and piece.getchannel('A').getextrema() == (0,255)
assert int(art[215,690,3]) == 0, 'upper dish must not remain in the base image'
print('PASS: level 2 detached dish, window masks, signal wiring, level and rotation guards (static only).')
print('No Godot timing, rendering, clipping, pivot or visual quality was tested.')
