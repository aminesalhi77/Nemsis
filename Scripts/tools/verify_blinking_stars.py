#!/usr/bin/env python3
"""Static checks for the optional star field; not a Godot rendering test."""
from pathlib import Path

root = Path(__file__).resolve().parents[2]
stars = (root / 'Scripts/World/BlinkingStars.gd').read_text()
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'extends Node2D' in stars
assert 'var random_seed: int = 74291' in stars and 'rng.seed = random_seed' in stars
assert 'for i in range(star_count)' in stars and 'sin(_elapsed *' in stars
assert 'refresh_fps: float = 24.0' in stars and 'queue_redraw()' in stars
assert 'draw_circle' in stars and 'GameManager' not in stars and 'SaveManager' not in stars
assert 'BlinkingStars' not in world  # Part 1 is intentionally not integrated.
print('PASS: deterministic, throttled, standalone blinking stars (static only)')
