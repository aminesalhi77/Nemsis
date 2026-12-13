#!/usr/bin/env python3
"""Offline only: image and scene checks; not a visual or runtime test."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
assets=root/'Assets/Buildings/GoldVaultSpace'
empty=Image.open(assets/'GoldVault_Level_05_Empty.png').convert('RGBA')
full=Image.open(assets/'GoldVault_Level_05_Full.png').convert('RGBA')
assert empty.size == full.size == (1408,768)
for im in (empty,full):
    assert all(im.getpixel(pt)[3]==0 for pt in ((0,0),(1407,0),(0,767),(1407,767)))
    assert im.getpixel((640,150))[3]==255
for box in ((345,340,415,494),(568,446,653,592)):
    assert empty.crop(box).tobytes()!=full.crop(box).tobytes()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
a=(root/'Scripts/World/GoldVaultLevel5Activity.gd').read_text()
b=(root/'Scripts/Managers/Building.gd').read_text()
assert 'GoldVault_Level_05_Empty.png' in scene
assert any(f'max_level = {n}' in scene for n in range(5, 11))
assert '_building.current_level == 5 and not _building.is_ghost' in a
assert 'GameManager.current_gold' in a and 'GameManager.max_gold_capacity' in a
assert '"goldvault": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4]' in b
print('Level 5 vault asset and wiring checks passed; visual/runtime test required.')
