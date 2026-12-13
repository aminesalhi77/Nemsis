#!/usr/bin/env python3
"""Structural checks only; inspect the actual shadows in Godot on PC."""
from pathlib import Path
import re
r = Path(__file__).resolve().parents[2]
b = (r / 'Scripts/Managers/Building.gd').read_text()
s = (r / 'Scripts/Managers/BuildingGroundShadow.gd').read_text()
t = (r / 'Scripts/tests/test_building_ground_shadow.gd').read_text()
scenes = list((r / 'Scenes/Buildings').glob('*.tscn'))
assert len(scenes) >= 16
for scene in scenes:
    text = scene.read_text()
    if 'res://Scripts/Managers/Building.gd' in text:
        continue
    scripts = re.findall(r'\[ext_resource type="Script"[^\n]*path="res://([^"]+)', text)
    assert scripts, scene
    derived = (r / scripts[0]).read_text()
    assert derived.startswith('extends Building'), scene
    # Ground-level decorative path intentionally suppresses a building shadow.
    if scene.name == 'CityPath.tscn':
        assert 'func _setup_ground_shadow() -> void:\n\tpass' in derived
    else:
        assert 'func _setup_ground_shadow()' not in derived, scene
assert 'GroundShadowScript.new()' in b and '_ground_shadow.z_index = -1' in b
assert '_ground_shadow.visible = not is_ghost' in b
for function in ('_apply_level_visuals', 'set_ghost_mode', 'rotate_90'):
    body = b.split('func ' + function + '(', 1)[1].split('\nfunc ', 1)[0]
    assert '_update_ground_shadow()' in body, function
assert 'draw_circle' in s and 'queue_redraw()' in s and 'func _process(' not in s
assert 'save_game(' not in s and 'GameManager' not in s
assert 'larger footprint has larger shadow' in t and 'rotation changes rectangular shadow center' in t
print(f'PASS: shared footprint shadows wired to {len(scenes)} building scenes (static only)')
