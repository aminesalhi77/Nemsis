#!/usr/bin/env python3
"""Offline level-ten activity and pixel guards, not a Godot runtime test."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel10Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for item in ('_building.current_level == 10 and not _building.is_ghost',
             'GameManager.current_gold','GameManager.max_gold_capacity',
             'if ratio > 0.0:', 'if ratio >= 0.33:', 'if ratio >= 1.0:',
             'draw_texture(FULL, Vector2.ZERO)', '_soft_pulse',
             'lerpf(660.0, 710.0, travel)', 'Vector2(835, 643)', 'Vector2(693, 406)'):
    assert item in s,item
assert 'Level10Activity' in scene and 'GoldVaultLevel10Activity.gd' in scene
coins=Image.open(root/'Assets/Buildings/GoldVaultSpace/GoldVault_Level_10_Coins.png').convert('RGBA')
for x,y in ((835,643),(840,641),(693,406),(698,404)):
    assert coins.getpixel((x,y))[3]>0,(x,y)
for x,y in ((835,643),(840,641)): assert 813<=x<879 and 604<=y<658
for x,y in ((693,406),(698,404)): assert 678<=x<708 and 315<=y<431
im=Image.open(root/'Assets/Buildings/GoldVaultSpace/GoldVault_Level_10_Full.png').convert('RGBA')
for x in (660,670,680,690,700,710):
    r,g,b,a=im.getpixel((x,525)); assert a and g>150 and b>140 and g>r*1.25,(x,(r,g,b,a))
assert 'fposmod(_elapsed + 1.3, 9.6) / 2.8' in s
print('Level 10 activity static, coin and glass-pixel checks passed; visual/runtime review required.')
