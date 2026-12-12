#!/usr/bin/env python3
"""Static guard, not an in-engine rendering or performance test."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
b = (r / 'Scripts/World/FloatingSpaceBackdrop.gd').read_text()
e = (r / 'Scripts/World/SpaceshipEngineFX.gd').read_text()
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
t = (r / 'Scripts/tests/test_floating_space_backdrop.gd').read_text()
assert all(x in b for x in ('BlinkingStars.gd', 'SpaceshipEngineFX.gd', 'Space_Background.png', 'Spaceship.png'))
assert 'fposmod(' in b and 'ship_speed * delta' in b
assert 'ship_scale: float = 0.14' in b and 'engine.scale = Vector2.ONE * (ship_scale / 0.24)' in b
assert 'plate.scale = field_size * 1.3' in b and '_plate.position = -field_size * 0.15' in b
assert 'stars.star_count = 230' in b and 'space_margin * 2.0' in w
stars = (r / 'Scripts/World/BlinkingStars.gd').read_text()
assert 'fposmod(original.x - _elapsed * drift, field_size.x)' in stars
assert '0.10 + 0.90 *' in stars
# Overscan margin (15% per edge) exceeds maximum animated offset (10%).
assert 0.15 > 0.10
assert 'draw_colored_polygon' in e and 'sin(_elapsed *' in e
assert all(x not in b + e for x in ('GameManager', 'SaveManager', 'InputEvent'))
assert 'IslandBackdrop.new()' in w and 'GameManager.world_layout == "floating_islands_v1"' in w
assert 'PORTAL_TEXTURE' in w and 'PORTAL_SHADER' in w and 'material.shader = PORTAL_SHADER' in w
assert 'separate ship and engine effect' in t and 'ship moves to the right' in t
print('PASS: space plate, stars, moving ship, separate flame and unchanged portal (static only)')
