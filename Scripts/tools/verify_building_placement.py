#!/usr/bin/env python3
"""Source-level regression guards; real input, saving and visuals need Godot QA."""
from pathlib import Path
import re
import subprocess
ROOT = Path(__file__).resolve().parents[2]
def read(path):
    return (ROOT / path).read_text(encoding='utf-8')
def fn(src, name):
    m = re.search(r'^func ' + re.escape(name) + r'\([^\n]*\).*?(?=^func |\Z)', src, re.M | re.S)
    assert m, name
    return m.group(0)
shop = read('Scenes/shop_ui.gd')
bm = read('Scripts/Managers/BuildingManager.gd')
game = read('GameManager.gd')
building = read('Scripts/Managers/Building.gd')
hud = read('UIManager.gd')
start, cancel, place, settle = (fn(bm, n) for n in ('start_placement', 'cancel_placement', '_try_place_building', '_finalize_build_purchase'))
select = fn(shop, '_begin_building_placement')
assert 'spend_gold' not in select and 'add_inventory_item' not in select
assert all(x in select for x in ('purchase_scene', 'purchase_cost', 'purchase_inventory_item', 'start_placement(scene, 0)'))
assert start.index('current_ghost.is_ghost = true') < start.index('buildings_container.add_child(current_ghost)')
assert place.index('can_place_building') < place.index('_finalize_build_purchase') < place.index('set_ghost_mode(false)') < place.index('_occupy_footprint') < place.index('notify_building_placed')
assert 'was_new_placement and placed_ref.has_meta("purchase_scene")' in place
assert settle.index('get_building_count_by_type') < settle.index('consume_stored_building')
assert 'elif cost > 0 and not GameManager.spend_gold(cost)' in settle
assert 'consume_stored_building' not in cancel and 'spend_gold' not in cancel
assert '_set_placement_controls(false)' in place and '_set_placement_controls(false)' in cancel
assert '_set_placement_controls(true)' in start
assert 'CANCEL PLACEMENT' in fn(hud, '_setup_placement_cancel')
assert 'cancel_placement' in fn(hud, '_setup_placement_cancel')
consume = fn(game, 'consume_stored_building')
assert 'item_id.begins_with("building:")' in consume and 'inventory.erase(item_id)' in consume
assert 'SaveManager.save_game()' in fn(game, 'notify_building_placed')
assert '"TownHall": 0' in shop and 'PLACE OWNED' in fn(shop, '_make_building_card')
assert 'const WORLD_SPRITE_SCALE: float = 1.4' in building
assert 'sprite.scale *= WORLD_SPRITE_SCALE' in fn(building, '_ready')
assert 'grid_size' not in fn(building, '_ready')
assert 'add_inventory_item' in fn(game, 'purchase_mutant_larva')
for name in ('CombatScene.gd', 'TurnManager.gd'):
    old = subprocess.check_output(['git', 'show', f'origin/main:{name}'], cwd=ROOT, text=True)
    assert read(name) == old, name
print('PASS: deferred payment guards, legacy owned items, free hall, cancellation, unchanged footprints and larva routing (static only)')
