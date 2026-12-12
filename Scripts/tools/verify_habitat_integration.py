#!/usr/bin/env python3
"""Static wiring/regression checks; not engine, save, graphics or UI tests."""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[2]
shop = (root / 'Scripts/UI/ShopData.gd').read_text()
shop_ui = (root / 'Scenes/shop_ui.gd').read_text()
building = (root / 'Scripts/World/MutantHabitatBuilding.gd').read_text()
panel = (root / 'BuildingInfoPanel.gd').read_text()
gm = (root / 'GameManager.gd').read_text()
scenes = ('Pyro', 'Terra', 'Aqua', 'Mecha', 'Aether', 'Umbra', 'Prism')
cards = shop.split('const BUILDING_CARDS:', 1)[1].split('const MUTANT_CARDS:', 1)[0]
for gene in scenes:
    assert f'"scene": "{gene}Habitat"' in cards
    assert f'"{gene}Habitat": 300' in shop_ui
    assert (root / f'Scenes/Buildings/{gene}Habitat.tscn').is_file()
for retired in ('ManaWell', 'Blacksmith', 'DefenseTower', 'MilitaryBarracks', 'Aviary'):
    assert f'"scene": "{retired}"' not in cards
    assert (root / f'Scenes/Buildings/{retired}.tscn').is_file(), 'existing save scene must remain'
assert 'super.serialize_building()' in building and 'super.apply_saved_state(state)' in building
for term in ('habitat_id', 'habitat_slots', 'HabitatAssignments.assign', 'HabitatAssignments.remove',
             'SaveManager.save_game()', '_refresh_displayed_mutants()', 'rig.advance(delta)', 'GeneLight.new()'):
    assert term in building, term
assert '_on_habitat_assign_pressed' in panel and '_on_habitat_remove_pressed' in panel
for start, end, before in [
    ('func feed_mutant(', 'func _apply_mutant_level_gains(', 'owned_mutants.remove_at'),
    ('func sacrifice_merge_three_identical(', 'func get_owned_mutants_by_tier(', 'owned_mutants.remove_at'),
    ('func splice_mutants(', '# --- TASK 4', 'spend_gold(splice_cost)'),
]:
    body = gm.split(start, 1)[1].split(end, 1)[0]
    assert body.index('_mutant_referenced_by_habitat(') < body.index(before)
assert 'slots.size() != 4' in gm
print('PASS: store, habitat scenes, serialized slots, UI hooks and pre-consumption guards (static only).')
print('Godot semantics, saves, visual alignment, UI usability and performance are untested.')
