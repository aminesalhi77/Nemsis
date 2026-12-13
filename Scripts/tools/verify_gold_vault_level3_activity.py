#!/usr/bin/env python3
"""Offline level-three activity guards; does not run or visually test Godot."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel3Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for item in ('_building.current_level == 3 and not _building.is_ghost',
             'GameManager.current_gold', 'GameManager.max_gold_capacity',
             'if ratio > 0.0:', '_soft_pulse', 'start.lerp(control, sweep)',
             '0.28 + 0.16 * wave', '0.28 - 0.16 * wave',
             'Vector2(590, 458)', 'Vector2(718, 433)'):
    assert item in s,item
assert 'Level3Activity' in scene and 'GoldVaultLevel3Activity.gd' in scene
for (x,y,w,h), endpoints in [((568,415,49,57),((590,458),(596,456))),
                            ((704,398,38,45),((718,433),(725,431)))]:
    for px,py in endpoints:
        assert x <= px < x+w and y+h-h*.35 <= py < y+h
for name in ('GoldVault_Level_03_Empty.png','GoldVault_Level_03_Full.png'):
    im=Image.open(root/'Assets/Buildings/GoldVaultSpace'/name).convert('RGBA')
    assert im.size==(1408,768) and im.getpixel((0,0))[3]==0
assert 'fposmod(_elapsed + 1.0, 10.2) / 3.0' in s
print('Level 3 activity static/model checks passed; visual/runtime review required.')
