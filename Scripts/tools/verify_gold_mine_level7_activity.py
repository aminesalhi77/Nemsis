#!/usr/bin/env python3
"""Offline checks only: rendering, layering and visual quality require Godot."""
from pathlib import Path
import re
from PIL import Image
import numpy as np
root=Path(__file__).resolve().parents[2]
scene=(root/'Scenes/Buildings/GoldMine.tscn').read_text()
script=(root/'Scripts/World/GoldMineLevel7Activity.gd').read_text()
a=np.array(Image.open(root/'Assets/Buildings/GoldMineSpace/GoldMine_Level_07.png').convert('RGBA')).astype(np.int16)
assert a.shape==(768,1408,4) and a[:,:,3].min()==0 and a[:,:,3].max()==255
assert all(a[y,x,3]==0 for x,y in [(0,0),(1407,0),(0,767),(1407,767)])
assert 'res://Assets/Buildings/GoldMineSpace/GoldMine_Level_07.png' in scene
assert '[node name="Level7Activity" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 7 and not _building.is_ghost' in script
assert '_sprite.flip_h' in script and '_sprite.offset' in script
assert '_point_on_path' in script and 'PIPE_A' in script and 'PIPE_B' in script
assert 'ore' in script and 'gear is baked' in script
block=script.split('const LIGHTS:',1)[1].split('const PIPE_A',1)[0]
rects=[tuple(map(int,r)) for r in re.findall(r'Rect2\((\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)',block)]
assert len(rects)==4
for x,y,w,h in rects:
 p=a[y:y+h,x:x+w];r,g,b,alpha=(p[:,:,i] for i in range(4))
 assert ((g>110)&(b>100)&(g-r>35)&(alpha>200)).mean()>.8,(x,y,w,h)
for x,y in [(557,532),(570,538),(585,540),(600,536),(614,530),
            (542,584),(557,592),(575,598),(593,594),(610,584)]:
 assert a[y,x,3]>220 and a[y,x,:3].max()>80,(x,y)
print('PASS: level 7 lights, ore, pipe and gear highlight wiring (static only).')
print('Godot timing, material layering, background-matte edges and visual quality remain untested.')
