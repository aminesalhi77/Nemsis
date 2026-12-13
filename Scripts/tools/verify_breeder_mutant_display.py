#!/usr/bin/env python3
"""Static renderer and shared pad-coordinate checks; no Godot execution."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/BreederMutantDisplay.gd').read_text()
fx=(root/'Scripts/World/BreederAbsorptionFX.gd').read_text()
scene=(root/'Scenes/Buildings/Breeder.tscn').read_text()
assert 'BreederMutantDisplay.gd' in scene and 'parent="."' in scene
for token in ('parents.size() != 2', 'first == second', 'prefix == "Unrigged"', 'rig.auto_flex = false', 'rig.play("idle", true, 0.0)', 'rig.advance(delta)', '_building.is_ghost', '_sprite.flip_h'):
    assert token in s, token
points=lambda x: re.findall(r'Vector2\((\d+), (\d+)\)', x)
assert points(s)[:6] == points(fx)[:6]
building=(root/'Scripts/World/BreederBuilding.gd').read_text()
assert 'call("set_parent_snapshots", parents)' in building
assert 'call("set_parent_snapshots", [])' in building
print('PASS: isolated two-rig display and matching bubble pad coordinates (static only).')
