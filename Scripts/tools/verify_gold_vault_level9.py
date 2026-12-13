#!/usr/bin/env python3
"""Static level-nine asset and wiring checks, not a visual or runtime test."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
a=root/'Assets/Buildings/GoldVaultSpace'
e=Image.open(a/'GoldVault_Level_09_Empty.png').convert('RGBA')
f=Image.open(a/'GoldVault_Level_09_Full.png').convert('RGBA')
c=Image.open(a/'GoldVault_Level_09_Coins.png').convert('RGBA')
assert e.size==f.size==c.size==(1408,768)
for im in (e,f,c):
    assert all(im.getpixel(pt)[3]==0 for pt in ((0,0),(1407,0),(0,767),(1407,767)))
for box in ((125,350,267,468),(330,190,426,253),(798,280,922,373),(940,250,1021,354),(1055,235,1121,318),(750,451,1056,605),(1098,385,1201,549)):
    assert c.crop(box).getchannel('A').getbbox() is not None, box
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
s=(root/'Scripts/World/GoldVaultLevel9Activity.gd').read_text()
p=(root/'Scripts/tools/prepare_gold_vault_level9.py').read_text()
b=(root/'Scripts/Managers/Building.gd').read_text()
assert "('Full','GoldVault_Space_Level_10.png')" in p
assert 'GoldVault_Level_09_Empty.png' in scene and 'Level9Activity' in scene
assert any(f'max_level = {n}' in scene for n in range(9,11))
assert '_building.current_level == 9 and not _building.is_ghost' in s
assert 'GameManager.current_gold' in s and 'GameManager.max_gold_capacity' in s
assert '"goldvault": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4]' in b
print('Level 9 vault asset, concept mapping and wiring passed; visual/runtime review required.')
