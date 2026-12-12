#!/usr/bin/env python3
"""Static checks of visual-only sizing; not a Godot rendering test."""
from pathlib import Path
import re
r = Path(__file__).resolve().parents[2]
b = (r / 'Scripts/Managers/Building.gd').read_text()
s = (r / 'Scripts/Managers/BuildingGroundShadow.gd').read_text()
shader = (r / 'Scripts/Shaders/BuildingIslandLight.gdshader').read_text()
world = float(re.search(r'const WORLD_SPRITE_SCALE: float = ([\d.]+)', b).group(1))
island = float(re.search(r'const ISLAND_SPRITE_SCALE: float = ([\d.]+)', b).group(1))
assert abs(island / world - 0.75) < 1e-9
assert 'ISLAND_SPRITE_SCALE if _on_floating_islands() else WORLD_SPRITE_SCALE' in b
assert 'ISLAND_SHADOW_SCALE if _on_floating_islands() else 1.0' in b
assert '_base_sprite_scale = sprite.scale' in b
assert 'sprite.scale = _base_sprite_scale *' in b
assert 'position = Vector2((height - width)' in s
assert '* maxf(0.0, visual_scale)' in s
assert 'COLOR.rgb *=' in shader and not re.search(r'COLOR\s*(?:\.a|=)', shader)
assert '"size_x": grid_size.x' in b and '"grid_x": grid_position.x' in b
print('PASS: island art/shadow 75% previous size; save fields and alpha preserved (static only)')
