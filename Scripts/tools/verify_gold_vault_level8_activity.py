#!/usr/bin/env python3
"""Offline level-eight activity guards; not a visual or runtime test."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/GoldVaultLevel8Activity.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
for item in ('_building.current_level == 8 and not _building.is_ghost',
             'GameManager.current_gold','GameManager.max_gold_capacity',
             'if ratio > 0.0:', 'if ratio >= 1.0:', 'draw_texture(FULL, Vector2.ZERO)',
             '_soft_pulse', 'lerpf(601.0, 798.0, travel)',
             'Vector2(698, 250)', 'Vector2(590, 555)'):
    assert item in s,item
assert 'Level8Activity' in scene and 'GoldVaultLevel8Activity.gd' in scene
coins=Image.open(root/'Assets/Buildings/GoldVaultSpace/GoldVault_Level_08_Coins.png').convert('RGBA')
assert coins.size==(1408,768)
for x,y in ((698,250),(704,248),(590,555),(596,553)):
    assert coins.getpixel((x,y))[3] > 0,(x,y)
# Glints stay inside both low-fill regions and the central shelf at mid fill.
for x,y in ((698,250),(704,248)):
    assert 675<=x<729 and 85<=y<302 and 530<=x<875 and 185<=y<302
for x,y in ((590,555),(596,553)):
    assert 574<=x<611 and 535<=y<568
im=Image.open(root/'Assets/Buildings/GoldVaultSpace/GoldVault_Level_08_Full.png').convert('RGBA')
for x in (601,650,700,750,798):
    r,g,b,a=im.getpixel((x,351)); assert a and g>120 and b>120 and g>r*1.3,(x,(r,g,b,a))
assert 'fposmod(_elapsed + 1.4, 9.4) / 3.0' in s
print('Level 8 activity static, coin and strip-pixel checks passed; visual/runtime review required.')
