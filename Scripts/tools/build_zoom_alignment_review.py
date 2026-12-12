#!/usr/bin/env python3
"""Build diagnostic warning-cell data; never reads or changes player saves."""
from pathlib import Path
from hashlib import sha256
import json
import re
import numpy as np
from PIL import Image
from prototype_zoom_tiles import reduce_alpha_correct

ROOT = Path(__file__).resolve().parents[2]
LAYOUT = ROOT / 'Scripts/World/FloatingIslandLayout.gd'
ART = ROOT / 'Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Alpha_Draft.png'
OUTPUT = ROOT / 'Assets/Environment/Source/FloatingIslands/Zoom_Alignment_Review.json'
# Rounded candidate transform from the offline audit, not an approved calibration.
MATRIX = [[1.9357, 0.0009, -180.5354], [0.0009, 2.0436, 124.3059]]
PATTERN = r'\{"id": "([^"]+)", "global_origin": Vector2i\((-?\d+), (-?\d+)\), "origin": Vector2\(([\d.]+), ([\d.]+)\), "axis_x": Vector2\(([\d.-]+), ([\d.-]+)\), "axis_y": Vector2\(([\d.-]+), ([\d.-]+)\), "size": Vector2i\((\d+), (\d+)\)\}'


def main() -> None:
    rows = re.findall(PATTERN, LAYOUT.read_text())
    assert len(rows) == 3
    image = reduce_alpha_correct(np.asarray(Image.open(ART).convert('RGBA')))
    flagged = {}
    for ident, _, _, ox, oy, ax, ay, bx, by, nx, ny in rows:
        ox, oy, ax, ay, bx, by = map(float, (ox, oy, ax, ay, bx, by))
        flagged[ident] = []
        for x in range(int(nx)):
            for y in range(int(ny)):
                warning = False
                for u in (.1, .3, .5, .7, .9):
                    for v in (.1, .3, .5, .7, .9):
                        p = np.array([ox + ax*(x+u) + bx*(y+v), oy + ay*(x+u) + by*(y+v), 1])
                        xx, yy = np.rint(np.array(MATRIX) @ p).astype(int)
                        if not (0 <= xx < 2048 and 0 <= yy < 2048):
                            warning = True
                            continue
                        r, g, b, a = map(int, image[yy, xx])
                        warning |= not (a >= 250 and g > r * 1.07 and g > b * 1.2)
                if warning:
                    flagged[ident].append([x, y])
    payload = {'layout_sha256': sha256(LAYOUT.read_bytes()).hexdigest(),
               'art_sha256': sha256(ART.read_bytes()).hexdigest(),
               'matrix': MATRIX, 'flagged': flagged}
    OUTPUT.write_text(json.dumps(payload, indent=2) + '\n')
    print('Diagnostic warning cells:', {k: len(v) for k, v in flagged.items()})


if __name__ == '__main__':
    main()
