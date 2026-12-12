#!/usr/bin/env python3
"""Static checks only; layout and interactions require an in-engine PC review."""
from pathlib import Path
root = Path(__file__).resolve().parents[2]
s = (root / 'CombatScene.gd').read_text()
setup = s.split('func _setup_combat_ui(', 1)[1].split('\nfunc ', 1)[0]
assert 'ui_layer.add_child(auto_button)' in setup
assert 'util_row.add_child(auto_button)' not in setup
assert 'auto_button.theme = ui_theme' in setup
assert 'auto_button.pressed.connect(_on_auto_toggle_pressed)' in setup
presentation = s.split('func _set_attack_presentation(', 1)[1].split('\nfunc ', 1)[0]
assert '_ui_root.visible = not active' in presentation
assert 'auto_button.hide()' not in presentation and 'is_auto_battle =' not in presentation
assert 'auto_button.hide()' in s.split('func _show_combat_result(', 1)[1].split('\nfunc ', 1)[0]
layout = s.split('func _layout_combat_hud_regions(', 1)[1].split('\nfunc ', 1)[0]
assert 'auto_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)' in layout
assert 'auto_button.offset_right = utils_left + 116' in layout
assert 'util_row.offset_left = utils_left + 124' in layout
assert '(96 if not short_screen else 18)' in layout
formation = s.split('func _setup_team_sprites(', 1)[1].split('\nfunc ', 1)[0]
assert 'var front_y: float = 426.0' in formation and 'var row_step: float = 46.0' in formation
assert 'p_slot_root.position = player_positions[i]' in formation and 'e_slot_root.position = enemy_positions[i]' in formation
turn = s.split('func _refresh_turn_order_bar(', 1)[1].split('\nfunc ', 1)[0]
assert '54.0 if is_active else 48.0' in turn
assert 'portrait.texture = _portrait_cache.get(unit, null) as Texture2D' in turn
assert 'portrait.flip_h = not is_ally' in turn and 'select_enemy_target(captured_enemy)' in turn
print('PASS: independent Auto button, lowered formations and enlarged turn portraits (static only)')
