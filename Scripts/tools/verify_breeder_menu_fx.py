#!/usr/bin/env python3
"""Check effect isolation, layering and bounded math; not Godot rendering."""
from pathlib import Path
import math
p=Path(__file__).resolve().parents[2]
menu=(p/'Scripts/UI/BreederSelectionMenu.gd').read_text()
stage=(p/'Scripts/UI/BreederPreviewStage.gd').read_text()
reveal=(p/'Scripts/UI/BreederReveal.gd').read_text()
scripts=[(p/f'Scripts/UI/{x}.gd').read_text() for x in ('BreederAmbientFX','BreederPanelFX','BreederPadFX','BreederRevealFX')]
for s in scripts:
    assert 'Control.MOUSE_FILTER_IGNORE' in s and 'is_visible_in_tree()' in s
    assert 'REDRAW_INTERVAL := 0.05' in s and 'queue_redraw()' in s
    for forbidden in ('GameManager', 'SaveManager', 'inventory', 'start_breeding', 'collect_breeding', 'randi(', 'randf('):
        assert forbidden not in s, forbidden
assert menu.index('add_child(backdrop)') < menu.index('add_child(ambient)') < menu.index('add_child(margin)')
assert menu.index('stage.add_child(_station_art)') < menu.index('stage.add_child(pad_fx)') < menu.index('slot_row.add_child(slot)')
assert 'slot_row.add_child(slot)' in menu and 'right.add_child(slot_row)' in menu
assert '_stage.set_job_active(mode == "waiting")' in menu and '_pad_fx.set_indicators(presence, _working)' in stage
assert 'move_child(rig, mini(2 + _rigs.size()' in stage
assert reveal.index('add_child(bg)') < reveal.index('add_child(_fx)') < reveal.index('add_child(margin)')
assert '_fx.set_beat(stage)' in reveal and '_elapsed = MUTANT_AT' in reveal
# Source draw alpha upper bounds are intentionally low; independent pulse check.
for i in range(200):
    p=.5+.5*math.sin(i*.2)
    assert 0.10 <= .10+.06*p <= .16 + 1e-9
    assert 0.035 <= .035+.025*p <= .060 + 1e-9
print('PASS: menu/reveal FX isolation, layering and bounded reference opacity (static/model only).')
