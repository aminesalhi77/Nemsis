#!/usr/bin/env python3
"""Offline checks only: rendering, layering and visual quality require Godot."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
root=Path(__file__).resolve().parents[2]
scene=(root/'Scenes/Buildings/GoldMine.tscn').read_text()
script=(root/'Scripts/World/GoldMineLevel6Activity.gd').read_text()
a=np.array(Image.open(root/'Assets/Buildings/GoldMineSpace/GoldMine_Level_06.png').convert('RGBA')).astype(np.int16)
assert a.shape==(768,1408,4) and a[:,:,3].min()==0 and a[:,:,3].max()==255
assert all(a[y,x,3]==0 for x,y in [(0,0),(1407,0),(0,767),(1407,767)])
assert all(a[y,x,3]==0 for x,y in [(730,25),(788,15),(880,100)])
assert 'res://Assets/Buildings/GoldMineSpace/GoldMine_Level_06.png' in scene
assert '[node name="Level6Activity" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 6' in script and '_building.is_ghost' in script
assert '_sprite.flip_h' in script and '_sprite.offset' in script
assert 'draw_texture(LEFT_DRILL' in script and 'draw_texture(RIGHT_DRILL' in script
assert 'heat' in script and 'mouth' in script
for side,size in [('Left',(107,168)),('Right',(112,170))]:
 piece=Image.open(root/f'Assets/Buildings/GoldMineSpace/Effects/Level06_Drill{side}.png').convert('RGBA')
 assert piece.size==size and piece.getchannel('A').getextrema()==(0,255)
block=script.split('const SCREENS:',1)[1].split('var _elapsed',1)[0]
rects=[tuple(map(int,r)) for r in re.findall(r'Rect2\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)',block)]
assert len(rects)==5
for x,y,w,h in rects:
 p=a[y:y+h,x:x+w];r,g,b,alpha=(p[:,:,i] for i in range(4))
 assert ((g>110)&(b>100)&(g-r>35)&(alpha>200)).mean()>.55,(x,y,w,h)
print('PASS: level 6 twin drills, smelter, screens and smoke wiring (static only).')
print('Godot motion, approximate drill backing, magenta smoke cleanup and matte quality remain untested.')
