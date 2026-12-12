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
assert 'draw_colored_polygon' in e and 'sin(_elapsed *' in e
assert all(x not in b + e for x in ('GameManager', 'SaveManager', 'InputEvent'))
assert 'IslandBackdrop.new()' in w and 'GameManager.world_layout == "floating_islands_v1"' in w
assert 'PORTAL_TEXTURE' in w and 'PORTAL_SHADER' in w and 'material.shader = PORTAL_SHADER' in w
assert 'separate ship and engine effect' in t and 'ship moves to the right' in t
print('PASS: space plate, stars, moving ship, separate flame and unchanged portal (static only)')
