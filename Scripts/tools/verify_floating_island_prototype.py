#!/usr/bin/env python3
"""Static checks only; cannot certify image alignment or engine behavior."""
from pathlib import Path
root = Path(__file__).resolve().parents[2]
prototype = (root / 'Scripts/World/FloatingIslandsPrototype.gd').read_text()
guide = (root / 'Scripts/World/IslandGridGuide.gd').read_text()
layout = (root / 'Scripts/World/FloatingIslandLayout.gd').read_text()
scene = (root / 'Scenes/Prototype/FloatingIslandsPrototype.tscn').read_text()
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
for token in ('FloatingSpaceBackdrop.gd', 'Islands_Upscaled_Candidate.png', 'Portal_Vortex.png', 'GroundedPortal.gdshader', 'mat.shader = PORTAL_SHADER'):
    assert token in prototype, token
for island in ('upper_left', 'front', 'right'):
    assert f'"id": "{island}"' in layout
assert '"id": "portal"' not in layout and '"id": "bridge"' not in layout
assert 'island.scale = Vector2(0.5, 0.5)' in prototype
assert 'SeparateIslandGrids.gd' in guide and 'draw_polyline' in guide
assert 'FloatingIslandsPrototype.gd' in scene
assert 'FloatingIslandsPrototype' not in world
assert 'GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]' in world
assert all(x not in prototype for x in ('GameManager', 'SaveManager', 'BuildingManager'))
print('PASS: isolated prototype, three trial grids, original animated portal, guarded gameplay wiring (static only)')
