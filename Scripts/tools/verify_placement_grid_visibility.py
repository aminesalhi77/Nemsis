#!/usr/bin/env python3
"""Source-level checks only; Godot input/rendering still needs PC review."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
b = (r / 'Scripts/Managers/BuildingManager.gd').read_text()
p = (r / 'Scripts/World/FloatingIslandsPrototype.gd').read_text()
g = (r / 'Scripts/World/IslandGridGuide.gd').read_text()
t = (r / 'Scripts/tests/test_island_prototype_markers.gd').read_text()
def func(s, n):
    return s.split('func ' + n + '(', 1)[1].split('\nfunc ', 1)[0]
draw = func(w, '_draw')
assert 'if _show_footprint' in draw and '_draw_placement_grid()' in draw and '_draw_footprint_overlay()' in draw
assert '_draw_hover_overlay' not in draw and 'show_subtle_grid_lines' not in draw
assert 'draw_line(' in func(w, '_draw_placement_grid')
assert 'draw_multiline(_island_grid_line_segments' in func(w, '_draw_placement_grid')
assert 'is_footprint_on_map(cell, Vector2i.ONE)' in func(w, '_rebuild_island_grid_cache')
assert '_island_grid_line_segments.append(pts[edge])' in func(w, '_rebuild_island_grid_cache')
assert '_show_footprint = true' in func(w, 'set_placement_footprint_preview')
assert '_show_footprint = false' in func(w, 'clear_placement_footprint_preview')
assert 'set_placement_footprint_preview' in func(b, '_update_ghost_position')
assert 'clear_placement_footprint_preview' in func(b, 'cancel_placement')
assert 'clear_placement_footprint_preview' in func(b, '_try_place_building')
assert 'var _footprint: int = 0' in p and '_guide.placement_active = _footprint > 0' in p
assert 'done.pressed.connect(_end_placement)' in p and 'if placement_active:' in g
assert 'grid hidden in normal mode' in t and 'done hides grid and preview' in t
print('PASS: placement-only grid visibility for active map and isolated island prototype (static only)')
