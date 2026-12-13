#!/usr/bin/env python3
"""Source, alpha and independent range/sort models; no Godot or UI execution."""
from pathlib import Path
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parents[2]
menu=(root/'Scripts/UI/BreederSelectionMenu.gd').read_text()
rules=(root/'Scripts/UI/BreederRosterRules.gd').read_text()
stage=(root/'Scripts/UI/BreederPreviewStage.gd').read_text()
controller=(root/'Scripts/UI/BreederMenuController.gd').read_text()
for term in ('Background.png','Roster_Panel.png','Mutant_Card.png','Breed_Button.png','GridContainer.new()', 'range_grid.columns = 6','matches_ranges(candidate, ranges)','candidates.sort_custom(_sort_entries)','ProgressBar.new()', 'set_station_texture', 'select_mutant'):
    assert term in menu, term
for field in ('level','hp','speed','dna'):
    assert f'"{field}"' in rules
for term in ('not lo.is_valid_int()', 'int(lo) > int(hi)', 'value < int(lo)', 'value > int(hi)', 'sort_value'):
    assert term in rules, term
assert 'BreederPreviewStage.gd' in menu and 'set_parents(' in menu
assert 'rig.play("idle", true, 0.0)' in stage and 'rig.advance(delta)' in stage and 'Visuals.resolve(' in stage
assert '_view.set_station_texture(sprite.texture' in controller
base=root/'Assets/UI/Breeder'
for name in ('Roster_Panel','Mutant_Card','Filter_Control','Breed_Button','Dna_Bar','Secondary_Button','Close_Button','Header_Plate'):
    a=np.array(Image.open(base/f'{name}.png').convert('RGBA'))
    alpha=a[:,:,3]; rgb=a[:,:,:3].astype('int16')
    assert (alpha==0).any() and (alpha==255).any(), name
    spill=(alpha>32)&(rgb[:,:,0]>150)&(rgb[:,:,2]>140)&(rgb[:,:,1]<90)&((rgb[:,:,0]-rgb[:,:,1])>65)
    assert int(spill.sum())<15, (name,int(spill.sum()))
assert (base/'Background.png').is_file()
def matches(v, lo='', hi=''):
    if not lo and not hi: return True
    if any(x and (not x.isdecimal()) for x in (lo,hi)): return False
    if lo and hi and int(lo)>int(hi): return False
    return v is not None and (not lo or v>=int(lo)) and (not hi or v<=int(hi))
assert matches(8,'5','9') and not matches(8,'9','') and not matches(8,'9','5')
assert not matches(8,'bad','') and not matches(None,'1','') and matches(None)
print('PASS: breeder menu layout/filter/rig wiring and eight keyed alpha assets (static/model only).')
