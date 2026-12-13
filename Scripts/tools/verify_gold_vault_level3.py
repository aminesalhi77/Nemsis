#!/usr/bin/env python3
"""Offline level 3 checks; visual and engine testing remain necessary."""
from pathlib import Path
from PIL import Image
root = Path(__file__).resolve().parents[2]
assets = root/'Assets/Buildings/GoldVaultSpace'
empty = Image.open(assets/'GoldVault_Level_03_Empty.png').convert('RGBA')
full = Image.open(assets/'GoldVault_Level_03_Full.png').convert('RGBA')
assert empty.size == full.size == (1408, 768)
for image in (empty, full):
    assert all(image.getpixel(pt)[3] == 0 for pt in ((0,0),(1407,0),(0,767),(1407,767)))
    assert image.getpixel((640,150))[3] == 255
for box in ((568,415,617,472),(704,398,742,443)):
    assert empty.crop(box).tobytes() != full.crop(box).tobytes()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
script=(root/'Scripts/World/GoldVaultLevel3Activity.gd').read_text()
assert 'GoldVault_Level_03_Empty.png' in scene and 'Level3Activity' in scene
assert '_building.current_level == 3 and not _building.is_ghost' in script
assert 'GameManager.current_gold' in script and 'GameManager.max_gold_capacity' in script
assert 'left_dim' in script and 'draw_colored_polygon' in script
print('Level 3 vault asset and wiring checks passed; visual/runtime test required.')
