#!/usr/bin/env python3
"""Static/model regression checks, not a Godot execution test."""
from pathlib import Path
import re
root = Path(__file__).resolve().parents[2]
def read(path): return (root / path).read_text()
rules = read('Scripts/World/HabitatPurchaseRules.gd')
shop = read('Scenes/shop_ui.gd')
manager = read('Scripts/Managers/BuildingManager.gd')
building = read('Scripts/Managers/Building.gd')
habitat = read('Scripts/World/MutantHabitatBuilding.gd')
data = read('Scripts/UI/ShopData.gd')
genes = ('Pyro', 'Terra', 'Aqua', 'Mecha', 'Aether', 'Umbra', 'Prism')
assert '[300, 600, 1200]' in rules
for gene in genes:
    assert f'"{gene}Habitat"' in rules and f'"{gene}Habitat"' in data
    scene = read(f'Scenes/Buildings/{gene}Habitat.tscn')
    for level in range(1, 4):
        path = f'Assets/Buildings/Habitats/{gene}_Level_{level:02}.png'
        assert (root / path).is_file() and path in scene
assert 'for level in range(1, 4)' in shop
assert 'purchase_level == 1 and GameManager.get_inventory_count(item_id) > 0' in shop
assert 'manager.start_placement(scene, 0, purchase_level)' in shop
assert manager.index('current_ghost.current_level = initial_level') < manager.index('buildings_container.add_child(current_ghost)', manager.index('func start_placement'))
assert 'current_ghost.grid_size = current_ghost.footprint_for_level(initial_level)' in manager
assert 'purchase_level != 1 or item_id != "building:" + scene_name' in manager
assert 'cost != HabitatPurchaseRules.price(scene_name, purchase_level)' in manager
assert '"current_level": current_level' in building and '"upgrade_cost": upgrade_cost' in building
assert 'int(round(float(current_ghost.upgrade_cost) * 1.6))' in manager
assert 'int(round(float(upgrade_cost) * 1.6))' in building
assert 'HabitatRules.footprint(level)' in habitat
assert 'base *= _fine_footprint_factor' in habitat
print('PASS: habitat tier assets, pricing, initialization, inventory guards and persistence wiring (static only).')
