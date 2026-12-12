#!/usr/bin/env python3
"""Make a separate non-live edge cleanup candidate; not an alpha key."""
from hashlib import sha256
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DIR = ROOT / 'Assets/Environment/Source/FloatingIslands'
SOURCE = DIR / 'Zoom_Composite_2x_Alpha_Draft.png'
OUTPUT = DIR / 'Zoom_Composite_2x_Defringed_Draft.png'
EXPECTED = '8b4f2e9c0cad56188b4193b4d858d45a29280b8e8d1b560a824ee250b6fe30d9'
EDGE_DISTANCE = 12.0


def clean(source: np.ndarray) -> tuple[np.ndarray, int, int]:
    assert source.shape == (4096, 4096, 4)
    alpha = source[:, :, 3]
    distance = cv2.distanceTransform((alpha > 0).astype(np.uint8), cv2.DIST_L2, 3)
    output = source.copy()
    visible_count = hidden_count = 0
    for y in range(0, source.shape[0], 256):
        sl = slice(y, min(y + 256, source.shape[0]))
        block = source[sl]
        r = block[:, :, 0].astype(np.int16)
        g = block[:, :, 1].astype(np.int16)
        b = block[:, :, 2].astype(np.int16)
        a = block[:, :, 3]
        limit = np.maximum(r, b)
        # Cool green fringe rather than grass-like warm yellow-green. This is
        # only a heuristic: some real moss or foliage may be affected.
        suspect = (g > 45) & (g > limit) & (b * 100 >= r * 65)
        near_visible = (a > 0) & (distance[sl] <= EDGE_DISTANCE) & suspect
        hidden = (a == 0) & suspect
        selected = near_visible | hidden
        output[sl, :, 1][selected] = np.minimum(g[selected], limit[selected]).astype(np.uint8)
        visible_count += int(near_visible.sum())
        hidden_count += int(hidden.sum())
    return output, visible_count, hidden_count


def main() -> None:
    assert sha256(SOURCE.read_bytes()).hexdigest() == EXPECTED
    with Image.open(SOURCE) as im:
        source = np.asarray(im.convert('RGBA'))
    output, visible, hidden = clean(source)
    Image.fromarray(output, 'RGBA').save(OUTPUT, optimize=True)
    print('Saved non-live cleanup draft; visible/hidden colors changed:', visible, hidden)
    print('Alpha unchanged:', bool(np.array_equal(source[:, :, 3], output[:, :, 3])))


if __name__ == '__main__':
    main()
