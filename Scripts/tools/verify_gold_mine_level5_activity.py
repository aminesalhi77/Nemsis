#!/usr/bin/env python3
"""Offline checks only: rendering, layering and visual quality require Godot."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
root=Path(__file__).resolve().parents[2]
scene=(root/'Scenes/Buildings/GoldMine.tscn').read_text()
script=(root/'Scripts/World/GoldMineLevel5Activity.gd').read_text()
a=np.array(Image.open(root/'Assets/Buildings/GoldMineSpace/GoldMine_Level_05.png').convert('RGBA')).astype(np.int16)
assert a.shape==(768,1408,4) and a[:,:,3].min()==0 and a[:,:,3].max()==255
assert all(a[y,x,3]==0 for x,y in [(0,0),(1407,0),(0,767),(1407,767)])
assert 'res://Assets/Buildings/GoldMineSpace/GoldMine_Level_05.png' in scene
assert '[node name="Level5Activity" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 5' in script and '_building.is_ghost' in script
assert '_sprite.flip_h' in script and '_sprite.offset' in script
assert 'draw_texture(DRILL, DRILL_OFFSET)' in script and 'angle' in script
assert 'ore' in script and 'ring does not rotate' in script
piece=Image.open(root/'Assets/Buildings/GoldMineSpace/Effects/Level05_Drill.png').convert('RGBA')
assert piece.size==(82,79) and piece.getchannel('A').getextrema()==(0,255)
block=script.split('const CHAMBERS:',1)[1].split('var _elapsed',1)[0]
rects=[tuple(map(int,r)) for r in re.findall(r'Rect2\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)',block)]
assert len(rects)==2
for x,y,w,h in rects:
 p=a[y:y+h,x:x+w];r,g,b,alpha=(p[:,:,i] for i in range(4))
 assert ((g>135)&(b>120)&(g-r>30)&(alpha>200)).mean()>.90,(x,y,w,h)
print('PASS: level 5 drill, ring-light, chambers, belt and dust wiring (static only).')
print('Godot motion, inpainted drill backing, ore layering and matte quality remain untested.')
