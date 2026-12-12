#!/usr/bin/env python3
"""Static resource wiring checks; not Godot execution or visual validation."""
from pathlib import Path
import re

root = Path(__file__).resolve().parents[2]
genes = ('Pyro', 'Terra', 'Aqua', 'Mecha', 'Aether', 'Umbra', 'Prism')
script = (root / 'Scripts/World/MutantHabitatBuilding.gd').read_text()
assert 'extends Building' in script and 'HabitatRules.footprint(level)' in script
assert 'GeneLight.new()' in script and 'not ghost_active' in script
for gene in genes:
    path = root / f'Scenes/Buildings/{gene}Habitat.tscn'
    scene = path.read_text()
    assert f'habitat_gene = "{gene}"' in scene
    assert 'grid_size = Vector2i(3, 3)' in scene and 'max_level = 3' in scene
    assert 'base_income_per_tick = 0' in scene and 'max_storage = 0' in scene
    for match in re.findall(r'path="res://([^"]+)"', scene):
        assert (root / match).is_file(), (path, match)
    for level in range(1, 4):
        assert f'{gene}_Level_{level:02}.png' in scene
print('PASS: seven isolated habitat scenes reference their three art levels and prototype script.')
print('This check does not verify store, assignment, engine, saves, visuals or performance.')
