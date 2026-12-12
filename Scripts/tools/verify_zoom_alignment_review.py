#!/usr/bin/env python3
"""Validate review inputs and isolation, not Godot semantics or visual alignment."""
from hashlib import sha256
import json
from pathlib import Path
root = Path(__file__).resolve().parents[2]
layout = root / 'Scripts/World/FloatingIslandLayout.gd'
art = root / 'Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Alpha_Draft.png'
data = json.loads((root / 'Assets/Environment/Source/FloatingIslands/Zoom_Alignment_Review.json').read_text())
assert data['layout_sha256'] == sha256(layout.read_bytes()).hexdigest()
assert data['art_sha256'] == sha256(art.read_bytes()).hexdigest()
assert [len(data['flagged'][key]) for key in ('upper_left', 'front', 'right')] == [12, 7, 20]
assert data['matrix'] == [[1.9357, .0009, -180.5354], [.0009, 2.0436, 124.3059]]
s = (root / 'Scripts/World/ZoomAlignmentReview.gd').read_text()
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'ZoomAlignmentReview' not in world and 'Zoom_Composite_2x_Alpha_Draft.png' not in world
assert 'Layout.grids()' in s and 'warnings.has([x, y])' in s and 'PORTAL_SHADER' in s
assert all(x not in s for x in ('GameManager', 'SaveManager', 'save_game(', 'restore_saved_world'))
assert 'MOUSE_BUTTON_WHEEL_UP' in s and 'KEY_LEFT' in s
assert 'KEY_G:' in s and 'KEY_B:' in s and '_space.visible = _contrast_mode == 0' in s
assert 'KEY_O:' in s and '_old_art.transform = _transform' in s
assert 'Islands_Upscaled_Defringed.png' in s and 'old_sprite.scale = Vector2(0.5, 0.5)' in s
assert 'Grid warnings describe candidate only' in s
assert 'KEY_T:' in s and 'TileRenderer.new()' in s and '_single_art.visible = not _tiled_mode' in s
assert '_tile_renderer._clear_tiles()' in s and 'full images loaded; not a memory test' in s
assert all(k in s for k in ('KEY_1:', 'KEY_2:', 'KEY_3:', 'minf(6.0,'))
assert '_draw_footprint_guide()' in s and 'x + 4 <= size.x' in s
assert 'ignores buildings, occupancy' in s
print('PASS: preview data matches current art/layout and remains separate from playable world (static only)')
