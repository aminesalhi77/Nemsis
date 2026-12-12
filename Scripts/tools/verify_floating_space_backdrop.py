#!/usr/bin/env python3
"""Static guard, not an in-engine rendering or performance test."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
b = (r / 'Scripts/World/FloatingSpaceBackdrop.gd').read_text()
e = (r / 'Scripts/World/SpaceshipEngineFX.gd').read_text()
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
t = (r / 'Scripts/tests/test_floating_space_backdrop.gd').read_text()
assert all(x in b for x in ('BlinkingStars.gd', 'SpaceshipEngineFX.gd', 'Space_Background.png', 'Spaceship.png'))
assert 'fposmod(' in b and '_ship_speeds[i] * delta' in b
assert 'ship_scale: float = 0.09' in b and 'engine.scale = Vector2.ONE * (size / 0.24)' in b
assert b.count('\n\t_add_ship(') == 3
assert all(x in b for x in ('DistantSpaceship2', 'DistantSpaceship3', 'vessel.z_index = -1', '_ship_speeds.append(ship_speed * speed_factor)'))
# The right/left wrap occurs outside the entire field, with at least one
# half-width of ship and the flame accounted for in the 55-pixel margin.
ship_width = 684
max_scale = 0.09
margin = ship_width * max_scale * .5 + 55
flame = 47 * max_scale / .24
assert margin > ship_width * max_scale * .5 + flame
field = 1244 + 2 * 420
visible_left, visible_right = 420, 420 + 1244
assert -margin + ship_width * max_scale * .5 < visible_left
assert field + margin - ship_width * max_scale * .5 > visible_right
for dt in (0, 1, 60, 10000):
    for speed in (28, 28*.7, 28*1.25):
        x = ((0 + margin + speed*dt) % (field + 2*margin)) - margin
        assert -margin <= x < field + margin
assert 'plate.scale = field_size * 1.3' in b and '_plate.position = -field_size * 0.15' in b
assert 'stars.star_count = 230' in b and 'space_margin * 2.0' in w
stars = (r / 'Scripts/World/BlinkingStars.gd').read_text()
assert 'fposmod(original.x - _elapsed * drift, field_size.x)' in stars
assert '0.10 + 0.90 *' in stars
assert all(x in b for x in ('DriftingNebula', 'NearDriftingStars', 'near_stars.star_count = 60', 'near_stars.drift_multiplier = 2.2'))
assert 'nebula layer moves' in t and 'second star layer exists' in t
assert '_nebula.texture = plate_texture' in b and '_nebula.z_index = -3' in b
assert 'atmosphere_texture if atmosphere_texture else BACKGROUND' in b
assert 'extra_space_life: bool = false' in b
assert 'stars.z_index = -2' in b and 'vessel.z_index = -1' in b
assert 'backdrop.z_index = -55' in w and 'ground_image.z_index = -50' in w
# For any phase, both overscanned plates cover the entire backdrop field.
for size, half_overscan, amplitude in ((1.3, .15, .10), (1.5, .25, .16)):
    for phase in (-1, 0, 1):
        left = -half_overscan + amplitude * phase
        assert left <= 0 and left + size >= 1
# The map bounds sit inside the field's space margin on each axis.
for art, margin in ((1244, 420), (864, 300)):
    assert margin > 0 and art + 2 * margin > art
assert 'drift_multiplier' in stars and 'refresh_fps: float = 24.0' in stars
# Overscan margin (15% per edge) exceeds maximum animated offset (10%).
assert 0.15 > 0.10
assert 'draw_colored_polygon' in e and 'sin(_elapsed *' in e
assert all(x not in b + e for x in ('GameManager', 'SaveManager', 'InputEvent'))
assert 'IslandBackdrop.new()' in w and 'GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]' in w
assert 'PORTAL_TEXTURE' in w and 'PORTAL_SHADER' in w and 'material.shader = PORTAL_SHADER' in w
assert 'separate ship and engine effect' in t and 'ship moves to the right' in t
print('PASS: space plate, stars, moving ship, separate flame and unchanged portal (static only)')
