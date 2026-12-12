#!/usr/bin/env python3
"""Offline full-size tile/viewport model. Not a Godot renderer or live streamer."""
from pathlib import Path
from hashlib import sha256
import json
import math
import numpy as np
from PIL import Image
from prototype_zoom_tiles import reduce_alpha_correct

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Alpha_Draft.png'
OUTPUT = ROOT / '.cache/zoom_fullres_tiles'
TILE = 512
GUTTER = 4
LEVELS = 4


def halve_in_strips(image: np.ndarray) -> np.ndarray:
    h, w = image.shape[:2]
    assert h % 2 == 0 and w % 2 == 0
    output = np.empty((h // 2, w // 2, 4), dtype=np.uint8)
    # Bound intermediate float arrays; each strip has an even height.
    for y in range(0, h, 128):
        end = min(y + 128, h)
        output[y // 2:end // 2] = reduce_alpha_correct(image[y:end])
    return output


def padded_tile(image: np.ndarray, x: int, y: int) -> np.ndarray:
    h, w = image.shape[:2]
    cw, ch = min(TILE, w - x), min(TILE, h - y)
    x0, y0, x1, y1 = x - GUTTER, y - GUTTER, x + cw + GUTTER, y + ch + GUTTER
    block = image[max(y0, 0):min(y1, h), max(x0, 0):min(x1, w)]
    return np.pad(block, ((max(0, -y0), max(0, y1-h)), (max(0, -x0), max(0, x1-w)), (0, 0)), mode='edge')


def build() -> None:
    image = np.asarray(Image.open(SOURCE).convert('RGBA'))
    OUTPUT.mkdir(parents=True, exist_ok=True)
    meta = {'sha256': sha256(SOURCE.read_bytes()).hexdigest(), 'tile': TILE, 'gutter': GUTTER, 'levels': []}
    for level in range(LEVELS):
        h, w = image.shape[:2]
        folder = OUTPUT / str(level)
        folder.mkdir(exist_ok=True)
        count = 0
        for y in range(0, h, TILE):
            for x in range(0, w, TILE):
                Image.fromarray(padded_tile(image, x, y), 'RGBA').save(folder / f'{x//TILE}_{y//TILE}.png')
                count += 1
        meta['levels'].append({'width': w, 'height': h, 'count': count})
        if level + 1 < LEVELS:
            image = halve_in_strips(image)
    (OUTPUT / 'manifest.json').write_text(json.dumps(meta, indent=2) + '\n')
    print('Generated offline levels:', [(e['width'], e['height'], e['count']) for e in meta['levels']])


def visible_tiles(zoom: float, cx: float, cy: float, vw: float, vh: float):
    """Model only: concept spans 2048 units, no overscan or streaming costs."""
    assert zoom > 0 and vw > 0 and vh > 0
    level = max(0, min(LEVELS-1, math.floor(math.log2(2.0 / zoom))))
    resolution = 4096 // (2 ** level)
    left = max(0.0, cx - vw / (2 * zoom)); right = min(2048.0, cx + vw / (2 * zoom))
    top = max(0.0, cy - vh / (2 * zoom)); bottom = min(2048.0, cy + vh / (2 * zoom))
    if left >= right or top >= bottom:
        return level, set()
    s = resolution / 2048.0
    x0 = int(math.floor(left*s/TILE)); x1 = int(math.ceil(right*s/TILE))
    y0 = int(math.floor(top*s/TILE)); y1 = int(math.ceil(bottom*s/TILE))
    return level, {(x, y) for y in range(y0, y1) for x in range(x0, x1)}


if __name__ == '__main__':
    build()
