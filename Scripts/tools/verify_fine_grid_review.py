#!/usr/bin/env python3
"""Static guard for conversion review; not a save or Godot execution test."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
s = (r / 'Scripts/World/IslandFineGridReview.gd').read_text()
t = (r / 'Scripts/tests/test_island_fine_grid_review.gd').read_text()
w = (r / 'Scripts/Managers/WorldMap.gd').read_text()
save = (r / 'Scripts/Managers/SaveManager.gd').read_text()
assert 'IslandFineGridReview' in w and 'IslandFineGridReview' not in save
assert '@export var enable_experimental_fine_grid_conversion: bool = false' in w
assert 'inspect_island_save(records, old_islands, "floating_islands_v1")' in s
assert 'inspect_island_save(draft["records"], target, "floating_islands_v2")' in s
for x in ('approval_required', 'stale_review', 'modified_review', 'stale_conversion', 'duplicate(true)', '"stored_gold", "upgrade_time_remaining"'):
    assert x in s, x
assert all(x not in s for x in ('FileAccess', 'save_game(', 'GameManager', 'queue_free(', 'go_to_base'))
for x in ('approval required', 'only volatile data can refresh', 'move invalidates approval', 'modified preview rejected', 'missing scene rejected'):
    assert x in t, x
print('PASS: old/new preflight and approval/stale/tamper guards (static only)')
