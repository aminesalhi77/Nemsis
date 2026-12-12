#!/usr/bin/env python3
"""Structural tests only; Godot manual tests must still run on PC."""
from pathlib import Path
r = Path(__file__).resolve().parents[2]
s = (r / 'Scripts/World/IslandGridRuntime.gd').read_text()
p = (r / 'Scripts/World/FloatingIslandsPrototype.gd').read_text()
t = (r / 'Scripts/tests/test_island_grid_runtime.gd').read_text()
def body(text, fn):
    return text.split('func ' + fn + '(', 1)[1].split('\nfunc ', 1)[0]
commit = body(s, 'set_footprint')
assert commit.index('if not can_set(') < commit.index('_erase_entry_cells(id)') < commit.index('_entries[id] =')
assert 'cells[cell] != id' in body(s, 'can_set')
assert 'duplicate(true)' in body(s, 'occupancy_snapshot') and 'duplicate(true)' in body(s, 'entries_snapshot')
assert all(x not in s for x in ('SaveManager', 'GameManager', 'FileAccess', 'save_game'))
assert '_grid_runtime.configure(trial_islands)' in p and '_grid_runtime.set_footprint' in p
for x in ('invalid move does not alter occupancy', 'invalid expansion keeps old footprint', 'snapshot cannot mutate runtime'):
    assert x in t, x
print('PASS: atomic island occupancy and isolated prototype usage (static only)')
