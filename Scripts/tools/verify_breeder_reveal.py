#!/usr/bin/env python3
"""Check reveal asset paths and isolation; not Godot UI/animation execution."""
from pathlib import Path
import json, re
root=Path(__file__).resolve().parents[2]
s=(root/'Scripts/UI/BreederReveal.gd').read_text()
scene=(root/'Scenes/UI/BreederReveal.tscn').read_text()
shop=(root/'Scripts/UI/ShopData.gd').read_text()
fixture=(root/'Scripts/tests/test_breeder_reveal.gd').read_text()
for term in ('SETTLE_AT := 3.4', 'LARVA_AT := 5.0', 'MUTANT_AT := 7.2', '_parent_pool[_visual_rng.randi_range(0, _parent_pool.size() - 1)]', '_set_gene_icons(_result_genes)', 'MUTANT PREVIEW · HATCH LARVA TO OWN', '_elapsed = MUTANT_AT', 'dismissed.emit()', 'outcome.duplicate(true)'):
    assert term in s, term
for forbidden in ('GameManager', 'SaveManager', 'inventory', 'add_inventory_item', 'randi(', 'randf('):
    assert forbidden not in s, forbidden
assert 'BreederReveal.gd' in scene and 'child.genes[0] = "Prism"' in fixture
building=(root/'Scripts/World/BreederBuilding.gd').read_text()
collect=building.split('func collect_breeding()',1)[1].split('\nfunc ',1)[0]
assert collect.index('Transaction.complete(') < collect.index('var committed: Dictionary = _commit(result)')
assert collect.index('_commit(result)') < collect.index('committed["reveal_parents"]')
assert 'committed["reveal_outcome"] = outcome' in collect
rows=re.findall(r'"id": "(mutant_\d+)"[^}]+?"larva": "([^"]+)"',shop,re.S)
assert len(rows)==16 and len(set(x[0] for x in rows))==16
for mid,file in rows:
    assert (root/'Assets/UI/Theme'/file).is_file(), (mid,file)
data=json.loads((root/'Data/mutants.json').read_text())['mutants']
assert {m['id'] for m in data} == {mid for mid,_ in rows}
for gene in ('Pyro','Terra','Aqua','Mecha','Aether','Umbra','Prism'):
    assert (root/f'Assets/UI/ReferenceSkin/Gene_Glyph_{gene}.png').is_file()
print('PASS: isolated result reveal, 16 larva icons and seven glyphs (static only).')
