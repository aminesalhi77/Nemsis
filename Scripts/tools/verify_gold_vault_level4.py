#!/usr/bin/env python3
"""Offline checks only, not a Godot or visual test."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
assets=root/'Assets/Buildings/GoldVaultSpace'
empty=Image.open(assets/'GoldVault_Level_04_Empty.png').convert('RGBA')
full=Image.open(assets/'GoldVault_Level_04_Full.png').convert('RGBA')
assert empty.size == full.size == (1408,768)
for im in (empty,full):
    assert all(im.getpixel(pt)[3] == 0 for pt in ((0,0),(1407,0),(0,767),(1407,767)))
    assert im.getpixel((640,150))[3] == 255
for box in ((568,415,617,472),(1074,300,1132,354)):
    assert empty.crop(box).tobytes() != full.crop(box).tobytes()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
activity=(root/'Scripts/World/GoldVaultLevel4Activity.gd').read_text()
building=(root/'Scripts/Managers/Building.gd').read_text()
assert 'GoldVault_Level_04_Empty.png' in scene
assert any(f'max_level = {n}' in scene for n in range(4, 11))
assert '_building.current_level == 4 and not _building.is_ghost' in activity
assert 'GameManager.current_gold' in activity and 'GameManager.max_gold_capacity' in activity
assert '"goldvault": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4]' in building
assert 'or key == "goldvault"' in building and 'manager.can_expand_building' in building
assert 'return vault_capacity_bonus * current_level' in building
print('Level 4 vault wiring, assets and footprint model checks passed; runtime test required.')
