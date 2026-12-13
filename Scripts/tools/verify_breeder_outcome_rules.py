#!/usr/bin/env python3
"""Offline reference model and source contract; no GDScript execution."""
from collections import Counter
from pathlib import Path
import json
root = Path(__file__).resolve().parents[2]
s = (root / 'Scripts/World/BreederOutcomeRules.gd').read_text()
fixture = (root / 'Scripts/tests/test_breeder_outcome_rules.gd').read_text()
for token in ('eligible_ids', 'template.get("id") != id_value', 'gene in first_genes or gene in second_genes', 'buckets[rarity].sort()', 'if not bucket.is_empty() else 0', 'rarity_roll >= calculated.total', 'candidate_roll >= bucket.size()'):
    assert token in s, token
assert 'RandomNumberGenerator' not in s and 'randf(' not in s and 'randi(' not in s
assert 'result.buckets.Common == ["p"]' in fixture
items = json.loads((root / 'Data/mutants.json').read_text())['mutants']
genes = {'Pyro', 'Terra', 'Aqua', 'Mecha', 'Aether', 'Umbra', 'Prism'}
rarities = {'Common', 'Rare', 'Epic', 'Legendary'}
assert len({m['id'] for m in items}) == len(items)
for m in items:
    assert m['genes'] and set(m['genes']) <= genes and m['rarity'] in rarities
# Model the planned overlap policy against the currently authored catalog.
for g1 in genes:
    for g2 in genes:
        pool = [m for m in items if {g1, g2} & set(m['genes'])]
        assert pool, (g1, g2)
        assert all({g1, g2} & set(m['genes']) for m in pool)
counts = Counter(m['rarity'] for m in items if 'Aqua' in m['genes'])
print('PASS: candidate source contract and all 49 gene-pair coverage (reference model only).')
print(f'Aqua-only example by rarity: {dict(counts)}; empty tiers require disclosed reweighting.')
