#!/usr/bin/env python3
"""Offline source and reference contracts; not Godot, crash or visual testing."""
from pathlib import Path
from copy import deepcopy
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/BreederBuilding.gd').read_text()
c=(root/'Scripts/UI/BreederMenuController.gd').read_text()
r=(root/'Scripts/UI/BreederReveal.gd').read_text()
f=(root/'Scripts/UI/BreederRevealFX.gd').read_text()
def fn(src,name): return src.split('func '+name+'(',1)[1].split('\nfunc ',1)[0]
start=fn(s,'start_preselected'); buy=fn(s,'buy_better_offer'); claim=fn(s,'collect_breeding')
assert 'result.station["better_offer_id"]' in start and start.index('better_offer_id') < start.index('_commit(result)')
for token in ('better_rank <= base_rank','premium_gems < BETTER_OFFER_GEMS','Transaction.complete','next_state.erase("better_offer_id")','GameManager.premium_gems -= BETTER_OFFER_GEMS','SaveManager.save_game()','breeding_state = old','GameManager.premium_gems = gems'):
    assert token in buy,token
assert 'committed["reveal_is_new"] = is_new' in claim
for token in ('helper._larva_texture(identity)','helper._portrait_texture(template)','silhouette.modulate = Color(0, 0, 0, 1)','KEEP ORIGINAL','buy_better_offer','_claim_original()'):
    assert token in c,token
assert c.index('column.add_child(larva)') < c.index('column.add_child(silhouette)')
for word in ('NEW MUTANT','_is_new','MUTANT', '4ca9ff','ff9e36','c46cff','ff4545'): assert word in r
assert 'set_rarity' in f and all(x in f for x in ('Common','Rare','Epic','Legendary'))
# The fixed offer is consumed on a successful purchase; failures roll back.
base={'outcome':'common','offer':'rare','gems':70}
def purchase(state,save):
    out=deepcopy(state)
    if out['gems']<50 or not out.get('offer'): return out
    out['gems']-=50;out['outcome']=out.pop('offer')
    return out if save else deepcopy(state)
assert purchase(base,False)==base
paid=purchase(base,True)
assert paid=={'outcome':'rare','gems':20} and purchase(paid,True)==paid
print('PASS: fixed better offer, rollback, silhouette and rarity reveal source/reference contracts; no Godot execution.')
