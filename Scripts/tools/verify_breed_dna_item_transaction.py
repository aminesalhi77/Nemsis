#!/usr/bin/env python3
"""Static contract and independent copy model, not Godot execution."""
from pathlib import Path
from copy import deepcopy
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/World/BreedDnaItemTransaction.gd').read_text()
f=(root/'Scripts/tests/test_breed_dna_item_transaction.gd').read_text()
for text in ('uid in busy_uids', 'ambiguous_mutant', 'already_full', 'roster.duplicate(true)', 'inventory.duplicate(true)', 'updated_inventory.erase(item_id)', 'Rules.item_gain(current'):
    assert text in s, text
assert 'GameManager' not in s and 'SaveManager' not in s
assert 'roster[0].breed_dna == 95' in f and 'updated.dna == 100' in f
roster=[{'uid':'a','breed_dna':95}]; items={'breed_dna_10':2}
r=deepcopy(roster); i=deepcopy(items); r[0]['breed_dna']=min(100,r[0]['breed_dna']+10); i['breed_dna_10']-=1
assert r[0]['breed_dna']==100 and i['breed_dna_10']==1 and roster[0]['breed_dna']==95 and items['breed_dna_10']==2
print('PASS: DNA consumable copy-only transaction contract (static/reference model only).')
