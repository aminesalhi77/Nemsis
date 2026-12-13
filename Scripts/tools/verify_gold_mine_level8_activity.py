#!/usr/bin/env python3
"""Offline checks only: rendering, layering and visual quality require Godot."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
root=Path(__file__).resolve().parents[2]
scene=(root/'Scenes/Buildings/GoldMine.tscn').read_text()
script=(root/'Scripts/World/GoldMineLevel8Activity.gd').read_text()
a=np.array(Image.open(root/'Assets/Buildings/GoldMineSpace/GoldMine_Level_08.png').convert('RGBA')).astype(np.int16)
assert a.shape==(768,1408,4) and a[:,:,3].min()==0 and a[:,:,3].max()==255
assert all(a[y,x,3]==0 for x,y in [(0,0),(1407,0),(0,767),(1407,767)])
assert np.all(a[672:754,400:514,3]==0)
assert 'res://Assets/Buildings/GoldMineSpace/GoldMine_Level_08.png' in scene
assert '[node name="Level8Activity" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 8' in script and '_building.is_ghost' in script
assert '_sprite.flip_h' in script and '_sprite.offset' in script
assert 'draw_texture(CUTTER' in script and 'vibration' in script
assert 'housing_occlusion' in script and 'VENTS' in script and 'draw_arc(' in script
piece=Image.open(root/'Assets/Buildings/GoldMineSpace/Effects/Level08_Cutter.png').convert('RGBA')
assert piece.size==(114,82) and piece.getchannel('A').getextrema()==(0,255)
block=script.split('const LIGHTS:',1)[1].split('const VENTS',1)[0]
rects=[tuple(map(int,r)) for r in re.findall(r'Rect2\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)',block)]
assert len(rects)==4
for x,y,w,h in rects:
 p=a[y:y+h,x:x+w];r,g,b,alpha=(p[:,:,i] for i in range(4))
 assert ((g>110)&(b>100)&(g-r>35)&(alpha>200)).mean()>.9,(x,y,w,h)
# Furnace and vents are opaque source artwork where animation is placed.
assert a[294,751,3]==255 and a[147,340,3]==255
print('PASS: level 8 cutter, lights, furnace, guarded conveyor and vents (static only).')
print('Godot motion, joint seam, belt occlusion and matte quality remain untested.')
