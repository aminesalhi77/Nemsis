#!/usr/bin/env python3
"""Offline asset sanity checks, not a visual or Godot import test."""
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[2]
src = root / 'Assets/Environment/Source/FloatingIslands'
out = root / 'Assets/Environment/FloatingIslands'
for name in ('Islands_Source.png', 'Space_Background_Source.png', 'Spaceship_Source.png'):
    assert (src / name).is_file(), name
with Image.open(out / 'Islands_Draft.png') as islands:
    assert islands.mode == 'RGBA' and islands.size == (2096, 1184)
    assert islands.getpixel((0, 0))[3] == 0
    assert islands.getpixel((628, 236))[3] == 255  # interior grass
    assert islands.getpixel((1048, 1183))[3] == 255  # source is clipped
with Image.open(out / 'Islands_Uncropped_Candidate.png') as candidate:
    assert candidate.mode == 'RGBA' and candidate.size == (1244, 864)
    left, top, right, bottom = candidate.getchannel('A').getbbox()
    assert left > 0 and top > 0 and right < candidate.width and bottom < candidate.height
    assert candidate.getpixel((0, 0))[3] == 0
with Image.open(out / 'Spaceship.png') as ship:
    assert ship.mode == 'RGBA' and ship.getpixel((0, 0))[3] == 0
    assert ship.getchannel('A').getextrema() == (0, 255)
with Image.open(out / 'Space_Background.png') as bg:
    assert bg.mode == 'RGB' and bg.size == (2752, 1536)
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'res://Assets/Environment/GroundedMap_BG.png' in world
assert 'Islands_Draft.png' not in world and 'Space_Background.png' not in world
assert 'GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]' in world
assert (root / 'Assets/Environment/Portal_Vortex.png').is_file()
assert (root / 'Scripts/Shaders/GroundedPortal.gdshader').is_file()
print('PASS: retained sources, draft alpha and guarded active map (static only)')
