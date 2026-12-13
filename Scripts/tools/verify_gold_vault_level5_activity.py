#!/usr/bin/env python3
"""Offline level-five visual guards; not an engine or visual test."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel5Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for item in ('_building.current_level == 5 and not _building.is_ghost',
             'GameManager.current_gold','GameManager.max_gold_capacity',
             'if ratio > 0.0:','_soft_pulse','start.lerp(control, sweep)',
             'slat_starts','slat_ends','Vector2(382, 461)','Vector2(594, 558)'):
    assert item in s,item
assert 'Level5Activity' in scene and 'GoldVaultLevel5Activity.gd' in scene
for (x,y,w,h), ends in [((345,340,70,154),((382,461),(388,459))),
                        ((568,446,85,146),((594,558),(600,556)))]:
    for px,py in ends:
        assert x <= px < x+w and y+h-h*.35 <= py < y+h
for name in ('GoldVault_Level_05_Empty.png','GoldVault_Level_05_Full.png'):
    im=Image.open(root/'Assets/Buildings/GoldVaultSpace'/name).convert('RGBA')
    assert im.size==(1408,768) and im.getpixel((0,0))[3]==0
assert 'fposmod(_elapsed + 2.1, 10.0) / 2.9' in s
print('Level 5 activity static/model checks passed; visual/runtime review required.')
