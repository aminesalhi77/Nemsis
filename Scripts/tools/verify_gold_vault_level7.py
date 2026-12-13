#!/usr/bin/env python3
"""Static level-seven checks, not a Godot runtime or visual test."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
a=root/'Assets/Buildings/GoldVaultSpace'
e=Image.open(a/'GoldVault_Level_07_Empty.png').convert('RGBA')
f=Image.open(a/'GoldVault_Level_07_Full.png').convert('RGBA')
assert e.size==f.size==(1408,768)
for im in (e,f):
    assert all(im.getpixel(pt)[3]==0 for pt in ((0,0),(1407,0),(0,767),(1407,767)))
    assert im.getpixel((640,150))[3]==255
for box in ((235,320,355,550),(1118,300,1238,480)):
    assert e.crop(box).tobytes()!=f.crop(box).tobytes()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
s=(root/'Scripts/World/GoldVaultLevel7Activity.gd').read_text()
b=(root/'Scripts/Managers/Building.gd').read_text()
assert 'GoldVault_Level_07_Empty.png' in scene and 'Level7Activity' in scene
assert any(f'max_level = {n}' in scene for n in range(7,11))
assert '_building.current_level == 7 and not _building.is_ghost' in s
assert 'GameManager.current_gold' in s and 'GameManager.max_gold_capacity' in s
assert '"goldvault": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4]' in b
print('Level 7 vault static checks passed; visual/runtime review required.')
