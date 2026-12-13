#!/usr/bin/env python3
"""Offline level-four activity and coordinate guards; no engine execution."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel4Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for item in ('_building.current_level == 4 and not _building.is_ghost',
             'GameManager.current_gold', 'GameManager.max_gold_capacity',
             'if ratio > 0.0:', '_soft_pulse', 'start.lerp(control, sweep)',
             'Vector2(394, 175)', 'Vector2(671, 314)', 'Vector2(949, 172)',
             'Vector2(590, 530)', 'Vector2(599, 548)', 'Vector2(590, 458)'):
    assert item in s,item
assert 'Level4Activity' in scene and 'GoldVaultLevel4Activity.gd' in scene
x,y,w,h=568,415,49,57
for px,py in ((590,458),(596,456)):
    assert x <= px < x+w and y+h-h*.35 <= py < y+h
for name in ('GoldVault_Level_04_Empty.png','GoldVault_Level_04_Full.png'):
    im=Image.open(root/'Assets/Buildings/GoldVaultSpace'/name).convert('RGBA')
    assert im.size==(1408,768) and im.getpixel((0,0))[3]==0
assert 'fposmod(_elapsed + 1.3, 9.0) / 2.7' in s
print('Level 4 activity static/model checks passed; visual/runtime review required.')
