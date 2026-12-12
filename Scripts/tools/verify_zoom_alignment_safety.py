#!/usr/bin/env python3
"""Static safety guard, not a Godot save or visual alignment test."""
from pathlib import Path
root = Path(__file__).resolve().parents[2]
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
layout = (root / 'Scripts/World/FloatingIslandLayout.gd').read_text()
save = (root / 'Scripts/Managers/SaveManager.gd').read_text()
audit = (root / 'Scripts/tools/audit_zoom_concept_alignment.py').read_text()
assert 'Islands_Upscaled_Defringed.png' in world
assert 'Zoom_Composite_2x_Alpha_Draft.png' not in world
for token in ('Vector2i(0, 0), "origin": Vector2(369, 125)',
              'Vector2i(20, 0), "origin": Vector2(595, 378)',
              'Vector2i(40, 0), "origin": Vector2(898, 285)',
              'Vector2i(9, 9)'):
    assert token in layout, token
assert '"world_layout": GameManager.world_layout' in save
assert 'estimateAffine2D' in audit and 'non-grass/low-alpha' in audit
assert all(token not in audit for token in ('write_text(', 'save_game(', 'open(OLD, "w"'))
print('PASS: original fallback art, existing grid anchors and save wiring retained; audit is diagnostic only')
