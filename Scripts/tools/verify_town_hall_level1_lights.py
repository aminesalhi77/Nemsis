#!/usr/bin/env python3
"""Offline checks only; does not test Godot rendering, animation or shaders."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
import cv2
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/TownHall.tscn').read_text()
code = (root/'Scripts/World/TownHallLevel1Lights.gd').read_text()
assert 'parent="Sprite2D"' in scene and 'res://Scripts/World/TownHallLevel1Lights.gd' in scene
assert '_building.current_level == 1 and not _building.is_ghost' in code
assert '_sprite.flip_h' in code and '_sprite.offset' in code
assert 'queue_redraw()' in code and '_redraw_elapsed >= 0.1' in code
block = code.split('const WINDOWS:',1)[1].split('const BEACON:',1)[0]
polygons = re.findall(r'PackedVector2Array\(\[(.*?)\]\)', block)
assert len(polygons) == 8
art = np.array(Image.open(root/'Assets/Buildings/TownHallColonial/TownHall_Level_01.png').convert('RGBA'))
for poly in polygons:
    pts = np.array([(int(x),int(y)) for x,y in re.findall(r'Vector2\((\d+),\s*(\d+)\)',poly)],dtype=np.int32)
    assert len(pts) == 4
    mask = np.zeros(art.shape[:2],dtype=np.uint8)
    cv2.fillPoly(mask,[pts],255)
    pix = art[mask > 0].astype(np.int16)
    # Each hand-authored mask should predominantly overlap warm luminous glass.
    warm = (pix[:,0] > 150) & (pix[:,0] - pix[:,2] > 45) & (pix[:,3] > 220)
    assert warm.mean() > .65, f'window mask may be misaligned: {pts.tolist()}, {warm.mean():.2f}'
print('PASS: level 1 light node, eight warm window masks, level and rotation guards (static only).')
print('Godot rendering, visual quality, timing and device performance remain untested.')
