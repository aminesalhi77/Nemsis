#!/usr/bin/env python3
"""Static check of radar icon coverage and chart arrow direction/rules."""
import json
import re
from pathlib import Path
root = Path(__file__).resolve().parents[2]
chart = json.loads((root / 'Data/gene_matchups.json').read_text())
radar = (root / 'Scripts/Mutants/GeneRadarView.gd').read_text()
icons = dict(re.findall(r'"(\w+)": preload\("res://([^\"]+)"\)', radar))
genes = chart['genes']
assert len(genes) == 7 and set(icons) == set(genes)
assert all((root / path).is_file() for path in icons.values())
assert 'GeneMatchups.multiplier(str(names[i]), str(names[target]))' in radar
assert '(i + step) % names.size()' in radar and 'for step in [1, 2]' in radar
assert 'OUTER if is_equal_approx(mult, 1.5) else INNER' in radar
for i, source in enumerate(genes):
    for step, expected in ((1, 1.5), (2, 1.25)):
        target = genes[(i + step) % len(genes)]
        assert chart['cycle'][str(step)] == expected, (source, target)
        assert chart['cycle'][str(len(genes)-step)] == (0.5 if step == 1 else 0.75)
print('PASS: seven existing gene icons and correctly directed +50%/+25% chart relationships (static only)')
