#!/usr/bin/env python3
"""Validate proposed matchup data and source wiring without running Godot."""
import json
from pathlib import Path
root = Path(__file__).resolve().parents[2]
chart = json.loads((root / 'Data/gene_matchups.json').read_text())
genes, cycle = chart['genes'], chart['cycle']
assert genes == ['Pyro','Terra','Aqua','Mecha','Aether','Umbra','Prism']
assert len(set(genes)) == 7
assert cycle == {'1':1.5,'2':1.25,'3':1.0,'4':1.0,'5':0.75,'6':0.5}
def mult(a,b):
    if a not in genes or b not in genes or a == b: return 1.0
    return cycle[str((genes.index(b) - genes.index(a)) % len(genes))]
for a in genes:
    values = [mult(a,b) for b in genes]
    assert sorted(values) == [0.5,0.75,1.0,1.0,1.0,1.25,1.5]
    for b in genes:
        assert mult(a,b) + mult(b,a) == 2
assert mult('Pyro','Terra') == 1.5 and mult('Terra','Pyro') == .5
assert mult('Pyro','Aqua') == 1.25 and mult('Aqua','Pyro') == .75
source=(root/'Scripts/Mutants/GeneMatchups.gd').read_text()
assert 'str(genes[0])' in source and 'first_gene(defender_genes)' in source
assert 'Data/gene_matchups.json' in source
catalog=json.loads((root/'Data/mutants.json').read_text())
for mutant in catalog['mutants']:
    for gene in mutant.get('genes', []):
        assert gene in genes, (mutant['name'],gene)
    for move in mutant.get('gene_attacks', []):
        assert move['gene'] in genes, (mutant['name'],move['gene'])
print('PASS: original seven-gene chart, paired +/-25% and +/-50%, neutral cases and catalog genes (static only)')
