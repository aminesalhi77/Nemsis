#!/usr/bin/env python3
"""Offline source/model checks; no Godot placement or rendering is performed."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[2]
shop=(root/'Scenes/shop_ui.gd').read_text()
bm=(root/'Scripts/Managers/BuildingManager.gd').read_text()
data=(root/'Scripts/UI/ShopData.gd').read_text()
scene=(root/'Scenes/Buildings/GoldVault.tscn').read_text()
game=(root/'GameManager.gd').read_text()
assert data.count('"scene": "GoldVault"')==1
assert '"GoldVault": 300' in shop and 'start_placement(scene, 0, purchase_level)' in shop
assert 'current_level =' not in scene and 'grid_size = Vector2i(2, 2)' in scene
assert 'GameManager.get_shop_building_count(scene_name)' in shop
for src in (shop, bm):
    assert 'var limit: int = GameManager.get_shop_building_limit(scene_name)' in src
    assert 'if built >= limit:' in src
assert 'if was_new_placement and placed_ref.has_meta("purchase_scene")' in bm
assert bm.index('if built >= limit:') < bm.index('GameManager.consume_stored_building(item_id)')
assert 'elif cost > 0 and not GameManager.spend_gold(cost)' in bm
for level in range(1,11):
    s=(root/f'Scripts/World/GoldVaultLevel{level}Activity.gd').read_text()
    assert re.search(r'if ratio >= 1\.0:\s*\n\s*draw_texture\(FULL, Vector2.ZERO\)',s), level
    assert f'_building.current_level == {level} and not _building.is_ghost' in s
print('PASS: level-one vault purchase guards and all-level full-art wiring (static/model only).')
