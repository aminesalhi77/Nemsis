#!/usr/bin/env python3
"""Static coverage checks only; actual rendering requires a Godot review."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
p = (r / 'Scripts/World/FloatingIslandsPrototype.gd').read_text()
a = (r / 'Scripts/World/IslandBuildingArtPreview.gd').read_text()
t = (r / 'Scripts/tests/test_island_building_art_preview.gd').read_text()
scenes = sorted((r / 'Scenes/Buildings').glob('*.tscn'))
assert len(scenes) == 16
for scene in scenes:
    assert f'"{scene.stem}"' in p and f'"{scene.stem}"' in t, scene.stem
for token in ('packed.instantiate()', 'sample.free()', 'sample.footprint_for_level(level)', 'sample.level_textures', 'Shadow.new()', 'PreviewSprite'):
    assert token in a, token
assert 'root.add_child(sample)' not in a and 'add_child(sample)' not in p
assert all(x not in a + p for x in ('GameManager', 'SaveManager', 'FileAccess'))
assert '_grid_runtime.set_footprint' in p and 'art.free()' in p
assert 'level 8 footprint' in t
print('PASS: isolated sprite/shadow previews for 16 building scene types (static only)')
