#!/usr/bin/env python3
"""Source contract checks only; no engine, save fault, or UI execution."""
from pathlib import Path
root = Path(__file__).resolve().parents[2]
read = lambda path: (root/path).read_text()
shop = read('Scripts/UI/ShopData.gd')
shop_ui = read('Scenes/shop_ui.gd')
inspector = read('BuildingInfoPanel.gd')
controller = read('Scripts/UI/BreederMenuController.gd')
station = read('Scripts/World/BreederBuilding.gd')
ui = read('UIManager.gd')
assert '"scene": "Breeder"' in shop and '"Breeder": 600' in shop_ui
assert 'get_shop_building_limit(scene_name)' in shop_ui
assert 'BreederSelectionMenu.tscn' in inspector and 'attach_station' in inspector and 'close_requested.connect' in inspector
assert 'preview_breeding_odds' in controller and 'cancel_breeding' in controller and 'start_breeding' in controller
collect = controller.split('func _claim_original()',1)[1]
assert collect.index('collect_breeding') < collect.index('RevealScene.instantiate()')
assert 'if not result.get("ok", false)' in collect and 'reveal_parents' in collect
assert 'func preview_parent_uids' in station and 'func start_timed_upgrade' in station
assert 'BreedDnaInventory.gd' in ui
for suffix in ('01','10','50','100'):
    assert f'breed_dna_{suffix}' in shop
assert 'BreederLampActivity.gd' in read('Scenes/Buildings/Breeder.tscn')
print('PASS: breeder shop, inspector, menu, reveal, DNA and FX source wiring; runtime not exercised.')
