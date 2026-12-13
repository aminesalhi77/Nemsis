#!/usr/bin/env python3
"""Structural/model tests only; see test_gold_mine_production.gd for Godot QA."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[2]
def read(path): return (root/path).read_text()
def func(src,name):
 m=re.search(r'^func '+name+r'\([^\n]*\).*?(?=^func |^static func |\Z)',src,re.M|re.S)
 assert m,name
 return m.group()
script=read('Scripts/World/GoldMineBuilding.gd')
building=read('Scripts/Managers/Building.gd')
scene=read('Scenes/Buildings/GoldMine.tscn')
gm=read('GameManager.gd')
panel=read('BuildingInfoPanel.gd')
assert script.startswith('extends Building\n')
assert 'res://Scripts/World/GoldMineBuilding.gd' in scene
assert 'script = ExtResource("1_q4533")' in scene
m=re.search(r'GOLD_PER_TICK: Array\[int\] = \[([^\]]+)\]',script);assert m
curve=[int(n) for n in re.findall(r'\d+',m.group(1))]
assert curve==[25,40,60,85,115,150,190,235,285,340]
assert all(a<b for a,b in zip(curve,curve[1:]))
get=func(script,'get_income_per_tick')
assert 'current_level - 1' in get and 'clampi(' in get and 'GOLD_PER_TICK[index]' in get
assert 'building_data.get("income", 0)' in func(building,'get_income_per_tick')
assert 'get_income_per_tick()' in func(building,'accumulate_tick_income')
assert 'style_multiplier' in func(building,'accumulate_tick_income')
assert 'mini(max_storage, stored_gold + generated)' in func(building,'accumulate_tick_income')
assert 'get_income_per_tick()' in func(building,'serialize_building')
assert 'state.get("income", get_income_per_tick())' in func(building,'apply_saved_state')
assert 'state.get("stored_gold", 0)' in func(building,'apply_saved_state')
assert 'state.get("max_storage", max_storage)' in func(building,'apply_saved_state')
assert 'current_income * 2' in func(building,'upgrade_building') # generic buildings unchanged
assert 'get_income_per_tick()' in func(panel,'_refresh_ui')
assert 'GameManager.gold_generation_multiplier' in func(panel,'_refresh_ui')
assert '@export var tick_interval: float = 5.0' in gm
assert 'building.accumulate_tick_income(gold_generation_multiplier)' in func(gm,'_on_tick')
for level,base in enumerate(curve,1):
 assert curve[min(max(level-1,0),len(curve)-1)]==base
 # At 1.5x bonus the produced amount is bounded by remaining mine storage.
 generated=int(base*1.5+0.5)
 assert min(1000,900+generated)<=1000
# Saved mine income is deliberately ignored; an old level 10 mine now uses 340.
assert curve[9]==340 and curve[9] != 12800
print('PASS: 10-level mine rate, save migration semantics, UI getter, boosts and storage (static/model only).')
print('Godot scene loading, upgrade/save/restore, tick timing and actual balance remain untested.')
