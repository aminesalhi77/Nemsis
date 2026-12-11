#!/usr/bin/env python3
"""Static validation for the next combat data layer. No Godot required."""
import json
from pathlib import Path
root = Path(__file__).resolve().parents[2]
data = json.loads((root / 'Data/mutants.json').read_text())['mutants']
expected = {'Common': 1, 'Rare': 2, 'Epic': 3, 'Legendary': 4}
genes = set(json.loads((root / 'Data/gene_matchups.json').read_text())['genes'])
authored, missing = [], []
for entry in data:
    moves = entry.get('gene_attacks', [])
    if not moves:
        missing.append(entry['name'])
        continue
    assert len(moves) == expected[entry['rarity']], (entry['name'], len(moves))
    assert len({m['id'] for m in moves}) == len(moves)
    assert all(m.get('name') and m.get('gene') in genes for m in moves)
    assert entry.get('genes') and entry['genes'][0] in genes
    authored.append(entry['name'])
assert len(authored) == 16, authored
assert 'Ember Serpent' in authored and 'Crow Reactor' in authored and 'Cheester' in authored
src = (root / 'Scripts/Mutants/GeneCombatRoster.gd').read_text()
assert 'GeneMatchups.first_gene(genes)' in src
assert 'GeneMatchups.versus_first_gene(gene, defender_genes)' in src
assert 'GeneMatchups.damage(amount, gene, defender_genes)' in src
assert 'move.get("damage", base_damage)' in src
print(f'PASS: {len(authored)} mutants have rarity-matched named attacks; {len(missing)} catalog entries lack authored attacks')
