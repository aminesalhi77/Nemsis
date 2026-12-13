#!/usr/bin/env python3
"""Offline wiring and pixel checks; Godot visual testing is still necessary."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
a=root/'Assets/Buildings/GoldVaultSpace'
empty=Image.open(a/'GoldVault_Level_06_Empty.png').convert('RGBA')
full=Image.open(a/'GoldVault_Level_06_Full.png').convert('RGBA')
assert empty.size==full.size==(1408,768)
for im in (empty,full):
    assert all(im.getpixel(pt)[3]==0 for pt in ((0,0),(1407,0),(0,767),(1407,767)))
    assert im.getpixel((640,150))[3]==255
for box in ((454,365,481,404),(509,303,545,348),(582,424,623,475)):
    assert empty.crop(box).tobytes()!=full.crop(box).tobytes(),box
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
s=(root/'Scripts/World/GoldVaultLevel6Activity.gd').read_text()
b=(root/'Scripts/Managers/Building.gd').read_text()
assert 'GoldVault_Level_06_Empty.png' in scene and 'Level6Activity' in scene
assert any(f'max_level = {n}' in scene for n in range(6,11))
assert '_building.current_level == 6 and not _building.is_ghost' in s
assert 'GameManager.current_gold' in s and 'GameManager.max_gold_capacity' in s
assert '"goldvault": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4]' in b
print('Level 6 vault assets and wiring passed; in-game appearance remains untested.')
