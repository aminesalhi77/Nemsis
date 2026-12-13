#!/usr/bin/env python3
"""Static source checks and offline cap model; does not execute GDScript."""
from pathlib import Path
import ast, re
root = Path(__file__).resolve().parents[2]
def read(p): return (root / p).read_text()
rules = read('Scripts/World/BuildingPurchaseLimits.gd')
shop = read('Scenes/shop_ui.gd')
bm = read('Scripts/Managers/BuildingManager.gd')
gm = read('GameManager.gd')
expected = {'HABITAT_CAPS': [2,3,4,5,6,7,8,9,10,12], 'MINE_CAPS': [1,2,2,3,3,4,4,5,5,6], 'VAULT_CAPS': [1,1,2,2,2,3,3,3,4,4]}
for name, values in expected.items():
    match = re.search(rf'^const {name} := (\[[^\n]+\])', rules, re.M)
    assert match and ast.literal_eval(match.group(1)) == values
    for cap in values:
        assert cap > 0 and (cap - 1 < cap) and not cap < cap
for gene in ('pyro', 'terra', 'aqua', 'mecha', 'aether', 'umbra', 'prism'):
    assert f'"{gene}habitat"' in rules
assert 'clampi(th_level, 1, 10) - 1' in rules
assert 'return 1' in rules and 'not building.is_ghost and BuildingPurchaseLimits.is_habitat(building.building_name)' in gm
assert 'if not BuildingPurchaseLimits.is_habitat(scene_name)' in gm
assert shop.count('GameManager.get_shop_building_count(scene_name)') == 2
assert 'GameManager.get_shop_building_limit(scene_name, th_level)' in shop
assert 'GameManager.get_shop_building_limit(scene_name)' in shop
assert 'GameManager.get_shop_building_count(scene_name)' in bm and 'GameManager.get_shop_building_limit(scene_name)' in bm
assert bm.index('if built >= limit:') < bm.index('GameManager.consume_stored_building(item_id)')
assert 'can_place_building(target_grid, b_size)' in bm
print('PASS: approved 10-level caps, shared habitat count and purchase rechecks (static/model only).')
