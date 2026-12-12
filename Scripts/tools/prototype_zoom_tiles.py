#!/usr/bin/env python3
"""Offline tiled LOD experiment; no live Godot integration or streaming.

Outputs a disposable prototype under .cache, not production assets. Requires
Pillow, NumPy and OpenCV. Levels are generated from the selected RGBA draft;
no output can contain more authentic detail than that source.
"""
from hashlib import sha256
from pathlib import Path
import json
import math
import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'Assets/Environment/Source/FloatingIslands/Zoom_Concept_Keyed_Draft.png'
OUTPUT = ROOT / '.cache/zoom_concept_tiles'
TILE = 512
GUTTER = 4
LEVELS = 3


def reduce_alpha_correct(rgba: np.ndarray) -> np.ndarray:
    """Halve in premultiplied space, unpremultiply for normal PNG storage."""
    h, w = rgba.shape[:2]
    assert h % 2 == 0 and w % 2 == 0
    f = rgba.astype(np.float32) / 255.0
    f[:, :, :3] *= f[:, :, 3:4]
    f = cv2.resize(f, (w // 2, h // 2), interpolation=cv2.INTER_AREA)
    a = f[:, :, 3:4]
    rgb = np.divide(f[:, :, :3], a, out=np.zeros_like(f[:, :, :3]), where=a > 1e-8)
    return np.rint(np.clip(np.concatenate((rgb, a), axis=2), 0, 1) * 255).astype(np.uint8)


def make_levels(image: np.ndarray) -> list[np.ndarray]:
    levels = [image]
    for _ in range(1, LEVELS):
        levels.append(reduce_alpha_correct(levels[-1]))
    return levels


def tiles_for(image: np.ndarray):
    """Yield core rectangles and gutters sampled from real neighboring pixels."""
    h, w = image.shape[:2]
    padded = np.pad(image, ((GUTTER, GUTTER), (GUTTER, GUTTER), (0, 0)), mode='edge')
    for ty in range(math.ceil(h / TILE)):
        for tx in range(math.ceil(w / TILE)):
            x, y = tx * TILE, ty * TILE
            cw, ch = min(TILE, w - x), min(TILE, h - y)
            yield tx, ty, x, y, cw, ch, padded[y:y + ch + 2 * GUTTER, x:x + cw + 2 * GUTTER].copy()


def main() -> None:
    image = np.asarray(Image.open(SOURCE).convert('RGBA'))
    OUTPUT.mkdir(parents=True, exist_ok=True)
    meta = {'source_sha256': sha256(SOURCE.read_bytes()).hexdigest(), 'tile_core': TILE, 'gutter': GUTTER, 'levels': []}
    for index, level in enumerate(make_levels(image)):
        folder = OUTPUT / f'level_{index}'
        folder.mkdir(exist_ok=True)
        tiles = []
        for tx, ty, x, y, cw, ch, rgba in tiles_for(level):
            filename = f'{tx}_{ty}.png'
            Image.fromarray(rgba, 'RGBA').save(folder / filename)
            tiles.append({'file': filename, 'x': x, 'y': y, 'width': cw, 'height': ch})
        meta['levels'].append({'width': level.shape[1], 'height': level.shape[0], 'tiles': tiles})
    (OUTPUT / 'manifest.json').write_text(json.dumps(meta, indent=2) + '\n')
    print('Offline prototype:', [(v['width'], v['height'], len(v['tiles'])) for v in meta['levels']])
    print('Disposable output:', OUTPUT)


if __name__ == '__main__':
    main()
