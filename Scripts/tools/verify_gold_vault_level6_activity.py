#!/usr/bin/env python3
"""Offline level-six security activity model; visual and engine tests required."""
from pathlib import Path
from PIL import Image
import math
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel6Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for item in ('_building.current_level == 6 and not _building.is_ghost',
             'GameManager.current_gold', 'GameManager.max_gold_capacity',
             'if ratio > 0.0:', '_soft_pulse', 'path[index].lerp(path[index + 1]',
             'Vector2(678, 508)', 'Vector2(985, 387)',
             'Vector2(464, 395)', 'Vector2(527, 339)', 'Vector2(598, 464)'):
    assert item in s,item
assert 'Level6Activity' in scene and 'GoldVaultLevel6Activity.gd' in scene
for (x,y,w,h), ends in [((454,365,27,39),((464,395),(469,394))),
                        ((509,303,36,45),((527,339),(532,337))),
                        ((582,424,41,51),((598,464),(604,462)))]:
    for px,py in ends:
        assert x <= px < x+w and y+h-h*.35 <= py < y+h
im=Image.open(root/'Assets/Buildings/GoldVaultSpace/GoldVault_Level_06_Full.png').convert('RGBA')
assert im.size==(1408,768) and im.getpixel((0,0))[3]==0
# Sampled ring anchors should remain close to cyan pixels, not the static metal.
for x,y in [(760,417),(780,382),(800,360),(820,342),(840,327),(860,318),(880,311),(900,307),(920,309),(940,319)]:
    found=False
    for yy in range(y-5,y+6):
        for xx in range(x-3,x+4):
            r,g,b,a=im.getpixel((xx,yy))
            if a and g>150 and b>130 and g>r*1.5:
                found=True;break
        if found: break
    assert found,(x,y)
assert 'fposmod(_elapsed + 1.0, 9.0) / 3.0' in s
print('Level 6 activity static/model and ring-pixel checks passed; visual/runtime review required.')
