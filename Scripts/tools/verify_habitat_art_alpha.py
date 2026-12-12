#!/usr/bin/env python3
"""Offline RGBA checks only; cannot establish semantic background removal."""
from pathlib import Path
import hashlib
import json
from PIL import Image
import numpy as np

root = Path(__file__).resolve().parents[2] / 'Assets/Buildings/Habitats'
manifest = json.loads((root / 'manifest.json').read_text())
expected = {f'{gene}_Level_{level:02}.png' for gene in
            ('Pyro', 'Terra', 'Aqua', 'Mecha', 'Aether', 'Umbra', 'Prism')
            for level in (1, 2, 3)}
entries = {e['file']: e for e in manifest['assets']}
assert set(entries) == expected
for name in sorted(expected):
    path = root / name
    assert hashlib.sha256(path.read_bytes()).hexdigest() == entries[name]['output_sha256']
    img = Image.open(path)
    assert img.mode == 'RGBA'
    data = np.asarray(img)
    alpha = data[:, :, 3]
    assert alpha.max() == 255 and alpha.min() == 0
    assert not alpha[0].any() and not alpha[-1].any()
    assert not alpha[:, 0].any() and not alpha[:, -1].any()
    assert not data[alpha == 0].any(), f'nonzero transparent RGB in {name}'
    assert set(np.unique(alpha)) <= {0, 255}
print('21 habitat assets: checksums, transparent borders and transparent RGB passed.')
print('These checks do not prove background-free interiors or visual quality.')
