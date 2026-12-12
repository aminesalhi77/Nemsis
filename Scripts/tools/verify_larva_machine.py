#!/usr/bin/env python3
"""Offline wiring and alpha checks, not a gameplay, visual or save test."""
from pathlib import Path
from PIL import Image
import json
import re

root = Path(__file__).resolve().parents[2]
scene = (root / 'Scenes/Buildings/LarvaMachine.tscn').read_text()
script = (root / 'Scripts/World/LarvaMachineBuilding.gd').read_text()
base = (root / 'Scripts/Managers/Building.gd').read_text()
manager = (root / 'Scripts/Managers/BuildingManager.gd').read_text()
shop = (root / 'Scripts/UI/ShopData.gd').read_text()
ui = (root / 'Scenes/shop_ui.gd').read_text()
assert 'grid_size = Vector2i(2, 2)' in scene and 'max_level = 3' in scene
assert '(2 if level <= 1 else 3) * _fine_footprint_factor' in script
assert 'maxi(grid_size.x, side)' in script and 'maxi(grid_size.y, side)' in script
assert 'manager.can_expand_building(self, footprint_for_level(current_level + 1))' in base
assert 'occupant != building' in manager and 'is_footprint_on_map' in manager
assert '"scene": "LarvaMachine"' in shop and '"LarvaMachine": 300' in ui
assert 'Hatch larvae in glass chambers' in shop
assert 'try_add_larva' in script and 'try_collect_larva' in script
assert 'ready_at' in script and 'SaveManager.save_game()' in script
panel = (root / 'BuildingInfoPanel.gd').read_text()
assert all(x in panel for x in ('try_add_larva', 'try_collect_larva', '_on_move_button_pressed', 'Building.format_seconds'))
assert 'Time.get_unix_time_from_system()' in script
assert 'GameManager.owned_mutants.append(mutant)' in script
assert 'GameManager.inventory = previous_inventory' in script and 'GameManager.owned_mutants.pop_back()' in script
assert 'larva_slots' in script and 'super.serialize_building()' in script and 'super.apply_saved_state(state)' in script
assert '_refresh_larva_display()' in script.split('func set_ghost_mode', 1)[1].split('func _refresh_larva_display', 1)[0]
assert all(f'"{rarity}": {hours}' in shop for rarity, hours in [('Common', 1), ('Rare', 4), ('Epic', 10), ('Legendary', 22)])
catalog = {m['id']: m for m in json.loads((root/'Data/mutants.json').read_text())['mutants']}
cards = shop.split('const MUTANT_CARDS:',1)[1].split('const LARVA_PRICES:',1)[0]
rows = re.findall(r'\{\s*"id":\s*"([^"]+)".*?"larva":\s*"([^"]+)"', cards, re.S)
assert len(rows) == 16
for identity, art in rows:
    assert identity in catalog and catalog[identity]['rarity'] in ('Common', 'Rare', 'Epic', 'Legendary')
    assert (root/'Assets/UI/Theme'/art).is_file()

assert 'sprite.scale = Vector2.ONE * factor' in script
for n in range(1, 4):
    rel = f'Assets/Buildings/LarvaMachine/Level_0{n}.png'
    assert f'res://{rel}' in scene
    im = Image.open(root / rel).convert('RGBA')
    a = im.getchannel('A')
    assert a.getextrema() == (0, 255)
    assert any(0 < count and 0 < i < 255 for i, count in enumerate(a.histogram()))
    assert im.getpixel((0, 0))[3] == 0
print('PASS: larva machine artwork, scene, shop and growth guards (static only).')
print('Game rendering, glass appearance, upgrade occupancy and save/reload are not tested.')
