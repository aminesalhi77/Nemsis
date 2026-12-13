#!/usr/bin/env python3
"""Static guards and an independent lock model, not Godot execution."""
from pathlib import Path
root=Path(__file__).resolve().parents[2]
g=(root/'GameManager.gd').read_text()
s=(root/'Scripts/World/BreederLocks.gd').read_text()
b=(root/'Scripts/World/BreederBuilding.gd').read_text()
f=(root/'Scripts/tests/test_breeder_locks.gd').read_text()
def fn(text,name): return text.split(f'func {name}(',1)[1].split('\nfunc ',1)[0]
locks=fn(g,'get_breeder_busy_uids')
assert 'BreederLocks.inspect(saved_buildings_snapshot)' in locks and 'BreederLocks.inspect(live)' in locks
assert 'not saved_result.ok or not live_result.ok' in locks
for name, first in [('feed_mutant','owned_mutants.remove_at'),('sacrifice_merge_three_identical','owned_mutants.remove_at'),('splice_mutants','spend_gold(splice_cost)')]:
    body=fn(g,name)
    assert body.index('is_mutant_breeding(') < body.index(first), name
assert 'return not state.uids.is_empty()' in fn(g,'is_mutant_breeding')
assert 'busy.has(ids[0])' in s and 'not state is Dictionary' in s
assert 'GameManager.get_breeder_busy_uids()' in b
assert 'Finished-but-unclaimed' in f
job={'parent_uids':['a','b'],'started_at':1000,'duration':60,'outcome_id':'child'}
def independent(records):
    busy=set()
    for rec in records:
        if rec.get('building_name') != 'Breeder' and 'breeding_state' not in rec: continue
        state=rec.get('breeding_state',{})
        if not isinstance(state,dict): return None
        if not state: continue
        ids=state.get('parent_uids',[])
        if len(ids)!=2 or ids[0]==ids[1] or any(not isinstance(x,str) or not x or x in busy for x in ids): return None
        busy.update(ids)
    return busy
assert independent([{'building_name':'Breeder','breeding_state':job}]) == {'a','b'}
assert independent([{'building_name':'Breeder','breeding_state':None}]) is None
assert independent([{'breeding_state':job},{'breeding_state':job}]) is None
print('PASS: saved/live breeding locks and consumption guards (static/reference model only).')
