#!/usr/bin/env python3
"""Static asset, wiring and growth checks; no engine or visual validation."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
a=root/'Assets/Buildings/GoldVaultSpace'
e=Image.open(a/'GoldVault_Level_08_Empty.png').convert('RGBA')
f=Image.open(a/'GoldVault_Level_08_Full.png').convert('RGBA')
c=Image.open(a/'GoldVault_Level_08_Coins.png').convert('RGBA')
assert e.size==f.size==c.size==(1408,768)
for im in (e,f,c):
    assert all(im.getpixel(pt)[3]==0 for pt in ((0,0),(1407,0),(0,767),(1407,767)))
assert e.getpixel((640,150))[3]==255 and c.getchannel('A').getbbox() is not None
assert c.crop((465,85,941,302)).getchannel('A').getbbox() is not None
assert c.crop((574,535,611,568)).getchannel('A').getbbox() is not None
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
s=(root/'Scripts/World/GoldVaultLevel8Activity.gd').read_text()
b=(root/'Scripts/Managers/Building.gd').read_text()
assert 'GoldVault_Level_08_Empty.png' in scene and 'Level8Activity' in scene
assert any(f'max_level = {n}' in scene for n in range(8,11))
assert '_building.current_level == 8 and not _building.is_ghost' in s
assert 'GameManager.current_gold' in s and 'GameManager.max_gold_capacity' in s
assert '"goldvault": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4]' in b and 'manager.can_expand_building' in b
print('Level 8 vault asset, scene, and growth checks passed; visual/runtime review required.')
