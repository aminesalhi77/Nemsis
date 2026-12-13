#!/usr/bin/env python3
"""Static checks for the Town Hall art set; does not launch Godot."""
from hashlib import sha256
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[2]
scene = (root / 'Scenes/Buildings/TownHall.tscn').read_text()
shop = (root / 'Scenes/shop_ui.gd').read_text()
building = (root / 'Scripts/Managers/Building.gd').read_text()
paths = [root / f'Assets/Buildings/TownHallColonial/TownHall_Level_{i:02}.png' for i in range(1, 11)]
assert 'grid_size = Vector2i(2, 2)' in scene
assert 'max_level = 10' in scene and '@export var max_level: int = 3' in building
assert 'scene_name in ["TownHall", "GoldMine"] or not ResourceLoader.exists(card_art)' in shop
assert '"TownHall": 0' in shop
assert scene.count('type="Texture2D"') == 10
assert 'level_textures = Array[Texture2D]([ExtResource("2_b11nw")' in scene
assert 'res://Assets/Buildings/TownHallColonial/TownHall_Level_01.png' in scene
for i, path in enumerate(paths, 1):
    assert path.is_file() # Godot generates import metadata on first import.
    image = Image.open(path)
    assert image.mode == 'RGBA' and image.size == (1312, 1199)
    alpha = image.getchannel('A')
    assert alpha.getextrema() == (0, 255)
    assert all(alpha.getpixel(pt) == 0 for pt in [(0, 0), (1311, 0), (0, 1198), (1311, 1198)])
    if i > 1:
        assert f'ExtResource("th_{i:02}")' in scene and f'res://Assets/Buildings/TownHallColonial/TownHall_Level_{i:02}.png' in scene
assert len({sha256(p.read_bytes()).digest() for p in paths}) == 10
print('Town Hall: 10 distinct transparent textures, ordered scene references, 2x2 starting footprint, level 10 cap and free shop entry verified')
