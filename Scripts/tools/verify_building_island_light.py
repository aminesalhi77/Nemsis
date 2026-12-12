#!/usr/bin/env python3
"""Static regression checks; not a shader compilation or Godot rendering test."""
from pathlib import Path
import re
r = Path(__file__).resolve().parents[2]
b = (r / 'Scripts/Managers/Building.gd').read_text()
s = (r / 'Scripts/Shaders/BuildingIslandLight.gdshader').read_text()
m = (r / 'Assets/Materials/BuildingIslandLight.tres').read_text()
bm = (r / 'Scripts/Managers/BuildingManager.gd').read_text()
def fn(src, name):
    return src.split('func ' + name + '(', 1)[1].split('\nfunc ', 1)[0]
setup = fn(b, '_setup_island_lighting')
assert '_on_floating_islands()' in setup
assert all(layout in fn(b, '_on_floating_islands') for layout in ('floating_islands_v1', 'floating_islands_v2'))
assert 'sprite.material == null' in setup and 'not sprite.use_parent_material' in setup
assert 'sprite.material = IslandLightMaterial' in setup
assert '_setup_island_lighting()' in fn(b, '_ready')
assert 'modulate = Color.WHITE' in fn(b, 'refresh_faction_tint')
assert 'get_faction_color' not in fn(b, 'refresh_faction_tint')
ghost = fn(b, 'set_ghost_mode')
assert '0.65' in ghost and 'refresh_faction_tint()' in ghost
assert 'set_ghost_mode(false)' in fn(bm, 'restore_saved_world')
assert 'set_ghost_mode(false)' in fn(bm, 'cancel_placement')
assert 'shader_type canvas_item' in s and 'COLOR.rgb *=' in s
assert not re.search(r'COLOR\s*(?:\.a|=)', s), 'shader must not override alpha or entire COLOR'
assert 'BuildingIslandLight.gdshader' in m
assert 'sprite.texture = level_textures[tex_index]' in fn(b, '_apply_level_visuals')
for scene in (r / 'Scenes/Buildings').glob('*.tscn'):
    assert 'res://Scripts/Managers/Building.gd' in scene.read_text()
    assert not re.search(r'^modulate\s*=\s*Color\(', scene.read_text(), re.M), scene
print('PASS: neutral placed colors, ghost restoration, sprite-only alpha-preserving lighting (static only)')
