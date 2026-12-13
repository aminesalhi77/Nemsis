#!/usr/bin/env python3
"""Static and pixel checks; cannot verify motion or Godot rendering."""
from pathlib import Path
from PIL import Image
import numpy as np
root = Path(__file__).resolve().parents[2]
scene = (root/'Scenes/Buildings/GoldMine.tscn').read_text()
script = (root/'Scripts/World/GoldMineLevel1Activity.gd').read_text()
shop = (root/'Scripts/UI/ShopData.gd').read_text()
p = root/'Assets/Buildings/GoldMineSpace/GoldMine_Level_01.png'
a = np.array(Image.open(p).convert('RGBA')).astype(np.int16)
assert a.shape == (768,1408,4) and a[:,:,3].min() == 0 and a[:,:,3].max() == 255
assert all(a[y,x,3] == 0 for x,y in [(0,0),(1407,0),(0,767),(1407,767)])
assert a[430,600,3] > 220 and a[430,600,1] > a[430,600,0] + 30
assert a[460,830,3] > 220 # Existing chute and gold.
assert a[360,940,3] > 220 # Existing drive gear.
assert 'res://Assets/Buildings/GoldMineSpace/GoldMine_Level_01.png' in scene
assert 'GoldMineSpace/GoldMine_Level_01.png' in shop
assert '[node name="Level1Activity" type="Node2D" parent="Sprite2D"]' in scene
assert '_building.current_level == 1 and not _building.is_ghost' in script
assert '_sprite.flip_h' in script and '_sprite.offset' in script
assert 'nugget' in script and 'lamp_wave' in script and 'partially' in script
print('PASS: level 1 art, lamp, ore and wheel coordinate/scene checks (static only).')
print('Godot rendering, dust placement, wheel illusion and background edges require visual review.')
