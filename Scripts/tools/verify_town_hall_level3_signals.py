#!/usr/bin/env python3
"""Offline structural/color checks only; not engine or visual tests."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
import cv2
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/TownHall.tscn').read_text()
code = (root/'Scripts/World/TownHallLevel3Signals.gd').read_text()
assert 'res://Scripts/World/TownHallLevel3Signals.gd' in scene
assert '[node name="Level3Signals" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 3 and not _building.is_ghost' in code
assert '_sprite.flip_h' in code and '_sprite.offset' in code
assert 'draw_arc(' in code and '_redraw_elapsed >= 0.1' in code
block = code.split('const WINDOWS:',1)[1].split('const ROOF_LAMPS:',1)[0]
polygons = re.findall(r'PackedVector2Array\(\[(.*?)\]\)', block)
assert len(polygons) == 8
art = np.array(Image.open(root/'Assets/Buildings/TownHallColonial/TownHall_Level_03.png').convert('RGBA'))
for poly in polygons:
    pts = np.array([(int(x),int(y)) for x,y in re.findall(r'Vector2\((\d+),\s*(\d+)\)',poly)],dtype=np.int32)
    assert len(pts) == 4
    mask = np.zeros(art.shape[:2],dtype=np.uint8)
    cv2.fillPoly(mask,[pts],255)
    pix = art[mask > 0].astype(np.int16)
    warm = (pix[:,0] > 150) & (pix[:,0] - pix[:,2] > 45) & (pix[:,3] > 220)
    assert warm.mean() > .65, f'misaligned level 3 window {pts.tolist()} {warm.mean():.2f}'
block = code.split('const ROOF_LAMPS:',1)[1].split('const PERIODS:',1)[0]
lamps = [(int(x),int(y)) for x,y in re.findall(r'Vector2\((\d+),\s*(\d+)\)',block)]
assert len(lamps) == 6
for x,y in lamps:
    pix = art[y-3:y+4,x-3:x+4,:3].astype(np.int16)
    assert ((pix[:,:,1] > 160) & (pix[:,:,2] > 160) & (pix[:,:,1] >= pix[:,:,0])).mean() > .25, (x,y)
print('PASS: level 3 window and roof-lamp positions, signal and level guards (static only).')
print('Godot timing, light blending, alignment and signal visibility remain untested.')
