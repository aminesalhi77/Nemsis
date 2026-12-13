#!/usr/bin/env python3
"""Static checks only: no engine or visual validation."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
a=root/'Assets/Buildings/GoldVaultSpace'
e=Image.open(a/'GoldVault_Level_10_Empty.png').convert('RGBA')
f=Image.open(a/'GoldVault_Level_10_Full.png').convert('RGBA')
c=Image.open(a/'GoldVault_Level_10_Coins.png').convert('RGBA')
assert e.size==f.size==c.size==(1376,768)
for im in (e,f,c):
    assert all(im.getpixel(pt)[3]==0 for pt in ((0,0),(1375,0),(0,767),(1375,767)))
for box in ((875,183,909,275),(678,315,708,431),(790,428,830,475),(922,440,956,534),(813,604,879,658)):
    assert c.crop(box).getchannel('A').getbbox() is not None,box
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
s=(root/'Scripts/World/GoldVaultLevel10Activity.gd').read_text()
p=(root/'Scripts/tools/prepare_gold_vault_level10.py').read_text()
b=(root/'Scripts/Managers/Building.gd').read_text()
assert "('Full','GoldVault_Space_Level_09_Reworked.png')" in p
assert 'GoldVault_Level_10_Empty.png' in scene and 'max_level = 10' in scene
assert '_building.current_level == 10 and not _building.is_ghost' in s
assert 'GameManager.current_gold' in s and 'GameManager.max_gold_capacity' in s
assert '"goldvault": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4]' in b
print('Level 10 vault mapping, asset, and wiring checks passed; visual/runtime review required.')
