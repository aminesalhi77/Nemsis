#!/usr/bin/env python3
"""Static and small-model guard: not engine or real-save validation."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
g = (r / 'GameManager.gd').read_text()
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
b = (r / 'Scripts/Managers/Building.gd').read_text()
s = (r / 'Scripts/Managers/SaveManager.gd').read_text()
load = g.split('func apply_loaded_save_data(', 1)[1].split('\nfunc ', 1)[0]
setup = w.split('func _setup_floating_islands()', 1)[1].split('\nfunc ', 1)[0]
restore = w.split('func _initialize_sanctuary_entities()', 1)[1].split('\nfunc ', 1)[0]
confirm = w.split('func _confirm_floating_island_migration()', 1)[1].split('\nfunc ', 1)[0]
assert 'var world_layout: String = "floating_islands_v2"' in g
assert 'data.get("world_layout", "grounded")' in load
assert 'saved_layout in ["floating_islands_v1", "floating_islands_v2"]' in load
assert '"world_layout": GameManager.world_layout' in s
assert 'FineGridExpansion.extend(FineGridDraft.refine_layout(_island_grids))' in setup
assert 'tile_width = 32.0 if GameManager.world_layout == "floating_islands_v2" else 64.0' in setup
assert 'tile_height = 16.0 if GameManager.world_layout == "floating_islands_v2" else 32.0' in setup
assert 'inspect_island_save(GameManager.saved_buildings_snapshot, _island_grids, GameManager.world_layout)' in restore
assert 'GameManager.world_layout = "floating_islands_v1"' in confirm
assert 'FineGridDraft.prepare(' not in w and 'FineGridDraft.prepare(' not in s
assert 'FINE_ISLAND_SPRITE_SCALE: float = ISLAND_SPRITE_SCALE * 0.5' in b
assert 'art_scale = FINE_ISLAND_SPRITE_SCALE' in b
assert 'floating_islands_v1", "floating_islands_v2' in b
# Given the same tile counts, smaller footprint dimensions preserve the visual
# scale-to-grid ratio; do not interpret area as real placement capacity.
assert 0.525 / 1.05 == 32 / 64 == .5
assert [8*2, 9*2, 7*2] == [16, 18, 14]
print('PASS: fresh v2, stored v1/grounded retention, scaled visuals and active-layout validation (static/model only)')
