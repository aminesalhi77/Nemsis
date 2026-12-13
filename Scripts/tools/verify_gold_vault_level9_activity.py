#!/usr/bin/env python3
"""Offline level-nine activity and pixel guards, not a Godot runtime test."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel9Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for item in ('_building.current_level == 9 and not _building.is_ghost',
             'GameManager.current_gold','GameManager.max_gold_capacity',
             'if ratio > 0.0:', 'if ratio >= 0.33:', 'if ratio >= 1.0:',
             'draw_texture(FULL, Vector2.ZERO)', '_soft_pulse',
             'path[index].lerp(path[index + 1]',
             'Vector2(176, 433)', 'Vector2(850, 560)'):
    assert item in s,item
assert 'Level9Activity' in scene and 'GoldVaultLevel9Activity.gd' in scene
coins=Image.open(root/'Assets/Buildings/GoldVaultSpace/GoldVault_Level_09_Coins.png').convert('RGBA')
for x,y in ((176,433),(182,431),(850,560),(856,558)):
    assert coins.getpixel((x,y))[3]>0,(x,y)
for x,y in ((176,433),(182,431)): assert 125<=x<267 and 350<=y<468
for x,y in ((850,560),(856,558)): assert 750<=x<1056 and 451<=y<605
im=Image.open(root/'Assets/Buildings/GoldVaultSpace/GoldVault_Level_09_Full.png').convert('RGBA')
for x,y in [(355,465),(375,415),(395,389),(415,375),(435,369),(455,368),(475,372),(495,380),(515,393),(535,412),(555,448)]:
    found=False
    for yy in range(y-6,y+7):
        for xx in range(x-4,x+5):
            r,g,b,a=im.getpixel((xx,yy))
            if a and g>150 and b>130 and g>r*1.5:
                found=True;break
        if found:break
    assert found,(x,y)
assert 'fposmod(_elapsed + 1.2, 9.8) / 3.3' in s
print('Level 9 activity static, coin and ring-pixel checks passed; visual/runtime review required.')
