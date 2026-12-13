#!/usr/bin/env python3
"""Offline asset and wiring checks; these do not replace Godot visual testing."""
from pathlib import Path
from PIL import Image
root = Path(__file__).resolve().parents[2]
assets = root/'Assets/Buildings/GoldVaultSpace'
empty = Image.open(assets/'GoldVault_Level_02_Empty.png').convert('RGBA')
full = Image.open(assets/'GoldVault_Level_02_Full.png').convert('RGBA')
assert empty.size == full.size == (1408,768)
for im in (empty,full):
    assert all(im.getpixel(xy)[3] == 0 for xy in ((0,0),(1407,0),(0,767),(1407,767)))
    assert im.getpixel((640,150))[3] == 255
for box in ((367,318,413,375),(568,415,617,472),(704,398,742,443)):
    assert empty.crop(box).tobytes() != full.crop(box).tobytes(), box
scene = (root/'Scenes/Buildings/GoldVault.tscn').read_text()
activity = (root/'Scripts/World/GoldVaultLevel2Activity.gd').read_text()
assert 'GoldVault_Level_02_Empty.png' in scene and 'Level2Activity' in scene
assert '_building.current_level == 2 and not _building.is_ghost' in activity
assert 'GameManager.current_gold' in activity and 'GameManager.max_gold_capacity' in activity
assert activity.count('Rect2(') >= 3
print('Level 2 vault asset and wiring checks passed; visual/runtime test required.')
