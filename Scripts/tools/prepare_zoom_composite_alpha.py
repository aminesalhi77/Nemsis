#!/usr/bin/env python3
"""Apply provisional reference alpha to the high-resolution, non-live draft."""
from pathlib import Path
from hashlib import sha256
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DIR = ROOT / 'Assets/Environment/Source/FloatingIslands'
COLOR = DIR / 'Zoom_Composite_2x_Draft.png'
MASK = DIR / 'Zoom_Concept_Keyed_Draft.png'
OUTPUT = DIR / 'Zoom_Composite_2x_Alpha_Draft.png'
HALO = 8


def fill_hidden_edge(block: np.ndarray) -> None:
    """Extend visible color into hidden pixels in-place, without changing alpha."""
    rgb = block[:, :, :3]
    known = block[:, :, 3] > 0
    rgb[~known] = 0
    for _ in range(HALO):
        old = known.copy()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            sy = slice(max(0, -dy), min(known.shape[0], known.shape[0] - dy))
            sx = slice(max(0, -dx), min(known.shape[1], known.shape[1] - dx))
            ty = slice(max(0, dy), min(known.shape[0], known.shape[0] + dy))
            tx = slice(max(0, dx), min(known.shape[1], known.shape[1] + dx))
            eligible = (~known[ty, tx]) & old[sy, sx]
            rgb[ty, tx][eligible] = rgb[sy, sx][eligible]
            known[ty, tx][eligible] = True


def main() -> None:
    assert sha256(COLOR.read_bytes()).hexdigest() == '25e245e458cf62b0588d9404e650b6360f507a62a48e9b6eabc4487a6cc33bf2'
    with Image.open(COLOR) as im:
        rgb = np.asarray(im.convert('RGB'))
    with Image.open(MASK) as im:
        alpha = np.asarray(im.convert('RGBA').getchannel('A').resize((4096, 4096), Image.Resampling.BILINEAR))
    assert rgb.shape == (4096, 4096, 3) and alpha.shape == (4096, 4096)
    rgba = np.dstack((rgb, alpha))
    del rgb, alpha
    # Operate with 8px overlaps so color extension is independent of tile edges.
    for y in range(0, 4096, 512):
        for x in range(0, 4096, 512):
            l, t = max(0, x - HALO), max(0, y - HALO)
            r, b = min(4096, x + 512 + HALO), min(4096, y + 512 + HALO)
            block = rgba[t:b, l:r].copy()
            fill_hidden_edge(block)
            rgba[y:y+512, x:x+512] = block[y-t:y-t+512, x-l:x-l+512]
    Image.fromarray(rgba, 'RGBA').save(OUTPUT, optimize=True)
    print('Saved non-live 4096px alpha draft; mask derives from prior 2048px concept.')


if __name__ == '__main__':
    main()
