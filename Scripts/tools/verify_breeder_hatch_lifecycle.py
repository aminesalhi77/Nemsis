#!/usr/bin/env python3
"""Source wiring and independent state model, not Godot execution."""
from copy import deepcopy
from pathlib import Path
root=Path(__file__).resolve().parents[2]
game=(root/'GameManager.gd').read_text()
shop=(root/'Scenes/shop_ui.gd').read_text()
machine=(root/'Scripts/World/LarvaMachineBuilding.gd').read_text()
tx=(root/'Scripts/World/BreederTransaction.gd').read_text()
def fn(source,name): return source.split('func '+name+'(',1)[1].split('\nfunc ',1)[0]
purchase=fn(game,'purchase_mutant_larva')
for token in ('shop.MUTANT_CARDS','shop.larva_price','premium_gems -= gem_cost','inventory[item_id] = int(amount) + 1','SaveManager.save_game()','inventory = previous','premium_gems = previous_gems','primary_written'):
    assert token in purchase,token
for name in ('try_add_larva','try_collect_larva'):
    block=fn(machine,name)
    assert 'SaveManager.save_game()' in block and 'larva_slots = previous_slots' in block
assert 'GameManager.inventory = previous_inventory' in fn(machine,'try_add_larva')
assert 'GameManager.owned_mutants.pop_back()' in fn(machine,'try_collect_larva')
assert 'GameManager._mutant_instance_counter = counter' in fn(machine,'try_collect_larva')
assert 'not is_finite(timestamp)' in machine and 'not is_finite(numeric_count)' in machine
assert 'Larva purchase failed:' in shop and 'Warning: primary save failed; purchase saved in backup only.' in shop
assert '"larva:" + state.outcome_id' in tx
# Each action applies a single committed state or rolls back all its fields.
base={'gems':100, 'inventory':0, 'slot':None, 'mutants':[], 'counter':4}
def apply(old, action, save):
    new=deepcopy(old)
    if action=='buy': new['gems']-=10;new['inventory']+=1
    if action=='add': new['inventory']-=1;new['slot']='child'
    if action=='collect': new['slot']=None;new['counter']+=1;new['mutants'].append('child')
    return new if save else deepcopy(old)
for action,state in [('buy',base),('add',{**base,'inventory':1}),('collect',{**base,'slot':'child'})]:
    assert apply(state,action,False)==state
    assert apply(state,action,True)!=state
b=apply(base,'buy',True); a=apply(b,'add',True); c=apply(a,'collect',True)
assert (c['gems'],c['inventory'],c['slot'],c['mutants'],c['counter'])==(90,0,None,['child'],5)
print('PASS: larva purchase/chamber lifecycle source contracts and independent rollback model; no Godot execution.')
