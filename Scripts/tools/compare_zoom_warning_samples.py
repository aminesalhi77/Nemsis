#!/usr/bin/env python3
"""Compare warning samples with the old map; not semantic segmentation."""
import json
import re
import numpy as np
from PIL import Image
from prototype_zoom_tiles import reduce_alpha_correct
from build_zoom_alignment_review import ART, LAYOUT, MATRIX, OUTPUT, PATTERN, ROOT

old = np.asarray(Image.open(ROOT / 'Assets/Environment/FloatingIslands/Islands_Uncropped_Candidate.png').convert('RGBA'))
new = reduce_alpha_correct(np.asarray(Image.open(ART).convert('RGBA')))
review = json.loads(OUTPUT.read_text())
matrix = np.asarray(MATRIX)
summary = {}
for row in re.findall(PATTERN, LAYOUT.read_text()):
    ident, _, _, ox, oy, ax, ay, bx, by, _, _ = row
    ox, oy, ax, ay, bx, by = map(float, (ox, oy, ax, ay, bx, by))
    fails = old_fails = alpha_fails = 0
    for x, y in review['flagged'][ident]:
        for u in (.1, .3, .5, .7, .9):
            for v in (.1, .3, .5, .7, .9):
                p = np.array([ox + ax*(x+u) + bx*(y+v), oy + ay*(x+u) + by*(y+v), 1])
                px, py = np.rint(p[:2]).astype(int)
                xx, yy = np.rint(matrix @ p).astype(int)
                r, g, b, a = map(int, new[yy, xx])
                if a >= 250 and g > r * 1.07 and g > b * 1.2:
                    continue
                fails += 1
                alpha_fails += int(a < 250)
                ro, go, bo, ao = map(int, old[py, px])
                old_fails += int(not (ao >= 250 and go > ro * 1.07 and go > bo * 1.2))
    summary[ident] = (fails, alpha_fails, old_fails)
print('Warning samples (new color failures, new alpha failures, old proxy failures):', summary)
assert summary == {'upper_left': (16, 0, 0), 'front': (10, 0, 0), 'right': (41, 0, 0)}
print('PASS: all warning samples opaque; color-only diagnostics cannot establish tile usability')
