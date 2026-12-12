#!/usr/bin/env python3
"""Check non-live detail trial identity and dimensions, not seam or art quality."""
from hashlib import sha256
from pathlib import Path
from PIL import Image
root = Path(__file__).resolve().parents[2]
d = root / 'Assets/Environment/Source/FloatingIslands'
trials = {
    'UpperLeft': ((0, 160, 1024, 1184), 'e95f92c1bd073f98d95776a8e03f06740eb5ff40f5d0e2ff5a7f2d615ea79b21'),
    'Front': ((512, 850, 1536, 1874), '42a8b090973806d1f2f7c307a491fd8a5cfe98be4d7e6f4380d3e61eed15b7a5'),
    'Right': ((1024, 450, 2048, 1474), '26f9bc05f7a92acbe433ed5ae6102f121070b69352edb74c8f0cda3c3e353998'),
    'Portal': ((1024, 0, 2048, 1024), '3864440a76a9cd682bc7a09bf72596435e14854515827a3c7ccc931eaf47ddec'),
}
with Image.open(d / 'Zoom_Concept_Reference.png') as source:
    assert source.size == (2048, 2048)
    for name, (box, expected_hash) in trials.items():
        x0, y0, x1, y1 = box
        assert 0 <= x0 < x1 <= source.width and 0 <= y0 < y1 <= source.height
        assert (x1-x0, y1-y0) == (1024, 1024)
        path = d / f'Zoom_{name}_Detail_Trial.png'
        assert sha256(path.read_bytes()).hexdigest() == expected_hash
        with Image.open(path) as image:
            assert image.size == (1024, 1024) and image.mode == 'RGB'
world = (root / 'Scripts/Managers/WorldMap.gd').read_text()
assert 'Detail_Trial' not in world
print('PASS: four identified 1024px non-live trials match recorded crops and hashes (static only)')
