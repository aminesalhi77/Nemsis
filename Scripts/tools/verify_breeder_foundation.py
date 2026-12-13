#!/usr/bin/env python3
"""Offline asset and source checks; not Godot, UI or visual proof."""
from pathlib import Path
from PIL import Image
import numpy as np
root = Path(__file__).resolve().parents[2]
scene = (root / 'Scenes/Buildings/Breeder.tscn').read_text()
script = (root / 'Scripts/World/BreederBuilding.gd').read_text()
data = (root / 'Scripts/UI/ShopData.gd').read_text()
assert 'building_name = "Breeder"' in scene and 'max_level = 3' in scene
assert 'grid_size = Vector2i(3, 3)' in scene
assert 'building_data["income"] = 0' in script and 'vault_capacity_bonus = 0' in script
assert '"scene": "Breeder"' in data
for level in range(1, 4):
    path = root / f'Assets/Buildings/Breeder/Breeder_Level_{level:02}.png'
    assert str(path.relative_to(root)) in scene
    a = np.asarray(Image.open(path).convert('RGBA'))
    alpha = a[:, :, 3]
    assert np.all(alpha[0] == 0) and np.all(alpha[-1] == 0)
    assert np.all(alpha[:, 0] == 0) and np.all(alpha[:, -1] == 0)
    assert .15 < (alpha > 0).mean() < .75
    assert np.all(a[alpha == 0, :3] == 0)
    rgb = a[:, :, :3].astype('int16')
    spill = (alpha > 100) & (rgb[:, :, 0] > 160) & (rgb[:, :, 2] > 150) & (rgb[:, :, 1] < 80)
    assert spill.sum() < 20, (level, spill.sum())
print('PASS: 3 breeder assets, transparent edges, scene references and shop listing (offline only).')
