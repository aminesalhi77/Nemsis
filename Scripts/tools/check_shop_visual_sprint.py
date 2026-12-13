#!/usr/bin/env python3
"""Offline guards for the visual-only shop pass; does not replace Godot testing."""
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[2]
shop = (root / 'Scenes/shop_ui.gd').read_text()
data = (root / 'Scripts/UI/ShopData.gd').read_text()
card = (root / 'Scenes/ShopCard.gd').read_text()
old_shop = subprocess.check_output(['git', 'show', 'origin/main:Scenes/shop_ui.gd'], cwd=root, text=True)
old_data = subprocess.check_output(['git', 'show', 'origin/main:Scripts/UI/ShopData.gd'], cwd=root, text=True)

def block(source, name):
    match = re.search(r'^func ' + name + r'\([^\n]*\).*?(?=^func |^# -|\Z)', source, re.M | re.S)
    assert match, name
    return match.group().strip()

# Building purchases settle on valid placement; larvae still use inventory.
# Check the UI does not deduct gold when starting a ghost.
manager = (root / 'GameManager.gd').read_text()
larva_purchase = block(manager, 'purchase_mutant_larva')
building_purchase = block(shop, '_begin_building_placement')
assert '"larva:" + mutant_id' in larva_purchase and 'add_inventory_item(item_id, 1)' in larva_purchase
assert 'owned_mutants.append' not in larva_purchase
assert '"building:" + scene_name' in building_purchase and 'start_placement(scene, 0, purchase_level)' in building_purchase
assert 'add_inventory_item' not in building_purchase and 'spend_gold' not in building_purchase
assert 'get_inventory_count(item_id) > 0' in building_purchase
assert 'item_id.begins_with("building:")' in block(manager, 'use_inventory_item')
assert 'item_id.begins_with("larva:")' in block(manager, 'use_inventory_item')
save = (root / 'Scripts/Managers/SaveManager.gd').read_text()
assert '"inventory": GameManager.inventory.duplicate(true)' in save
assert 'inventory = (data["inventory"] as Dictionary).duplicate(true)' in manager
for name in ('LARVA_PRICES', 'LARVA_HATCH_HOURS'):
    pattern = r'const ' + name + r': Dictionary = \{[^}]*\}'
    current = dict(re.findall(r'"(Common|Rare|Epic|Legendary)":\s*(\d+)', re.search(pattern, data).group()))
    previous = dict(re.findall(r'"(Common|Rare|Epic|Legendary)":\s*(\d+)', re.search(pattern, old_data).group()))
    assert all(current[k] == v for k, v in previous.items()), name
    assert current['Common'] == ('20' if name == 'LARVA_PRICES' else '1')
for identity, visual in [('Cheester', 'Rare'), ('Crystalline Sovereign', 'Legendary'), ('Wolfskin Warden', 'Epic')]:
    assert re.search(r'"name": "' + identity + r'".*?"visual_rarity": "' + visual + '"', data, re.S), identity
for rarity in ('Common', 'Rare', 'Epic', 'Legendary'):
    path = root / 'Assets/UI/ShopKit' / f'UI_Card_Frame_{rarity}.png'
    assert path.is_file() and (path.with_suffix('.png.import')).is_file(), path
    assert path.name in card
assert 'CARD_GAP := 28.0' in shop
assert 'CARD_GAP * 3.0) / 4.0' in shop
for art in ('Art_Booster.png', 'Art_GemPouch.png', 'Art_Tome.png', 'Art_Decor.png', 'Art_Armory.png'):
    path = root / 'Assets/UI/ShopKit' / art
    assert art in shop and path.is_file() and path.with_suffix('.png.import').is_file(), art
assert 'viewport_root.move_child(_backdrop, 2)' in shop
assert 'fallback.color = Color("160c22")' in shop
assert '_make_larva_medallion(str(entry.get("larva", "")), 64.0)' in shop
assert 'medallion.offset_top = -84.0' in shop
assert 'var active: bool = str(sid) == section_id' in shop
assert 'stage_row.add_child(_left_arrow)' in shop and 'stage_row.add_child(_right_arrow)' in shop
assert '_select_gene(gene)' in shop and 'plate.visible = active' in shop
for visible_width in (1300.0, 1800.0, 1920.0):
    width = max(235.0, (visible_width - 3 * 28.0) / 4.0)
    assert abs(4 * width + 3 * 28.0 - visible_width) < 0.001
# Every available building maps to real retained placement data and cropped art.
for scene in ('GoldMine', 'ManaWell', 'Blacksmith', 'DefenseTower', 'MilitaryBarracks', 'Aviary'):
    assert (root / f'Scenes/Buildings/{scene}.tscn').is_file(), scene
    preview = root / f'Assets/UI/ShopKit/Building_{scene}.png'
    assert preview.is_file() and preview.with_suffix('.png.import').is_file(), scene
assert larva_purchase.index('mutant_catalog.get') < larva_purchase.index('spend_gems') < larva_purchase.index('add_inventory_item')
assert building_purchase.index('ResourceLoader.exists') < building_purchase.index('start_placement')
assert 'SaveManager.save_game()' in block(manager, 'add_inventory_item')
assert 'purchase_failed.emit' in block(manager, 'use_inventory_item')
assert 'BUY LARVA' in shop and 'use_gem_action()' in shop
assert 'HATCH  ✦' not in shop
assert 'manager.start_placement(scene, 0, purchase_level)' in building_purchase
assert shop.count('start_placement(') == 1
assert 'ShopCard.gd' in (root / 'Scenes/ShopCard.tscn').read_text()
print('PASS: visual layout, placement routing, larva inventory guards and unchanged existing hatch prices and new common tier')
