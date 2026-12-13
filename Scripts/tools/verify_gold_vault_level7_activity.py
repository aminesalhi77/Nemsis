#!/usr/bin/env python3
"""Offline level-seven activity and fill guards; no Godot execution."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel7Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for item in ('_building.current_level == 7 and not _building.is_ghost',
             'GameManager.current_gold','GameManager.max_gold_capacity',
             'if ratio > 0.0:','if ratio >= 1.0:', 'draw_texture(FULL, Vector2.ZERO)',
             'Rect2(1118, 300, 120, 196)', '_soft_pulse',
             'start.lerp(control, sweep)', 'Vector2(267, 520)','Vector2(1163, 465)'):
    assert item in s,item
assert 'Level7Activity' in scene and 'GoldVaultLevel7Activity.gd' in scene
for (x,y,w,h), ends in [((235,320,120,230),((267,520),(273,518))),
                        ((1118,300,120,196),((1163,465),(1169,463)))]:
    for px,py in ends:
        assert x <= px < x+w and y+h-h*.35 <= py < y+h
for name in ('GoldVault_Level_07_Empty.png','GoldVault_Level_07_Full.png'):
    im=Image.open(root/'Assets/Buildings/GoldVaultSpace'/name).convert('RGBA')
    assert im.size==(1408,768) and im.getpixel((0,0))[3]==0
assert 'fposmod(_elapsed + 1.6, 10.3) / 3.0' in s
print('Level 7 activity static/model and fill checks passed; visual/runtime review required.')
