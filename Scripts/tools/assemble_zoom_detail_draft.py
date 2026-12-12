#!/usr/bin/env python3
"""Reproducible, non-live feathered concept assembly; not a seamlessness claim."""
from pathlib import Path
from hashlib import sha256
import numpy as np
import cv2
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / 'Assets/Environment/Source/FloatingIslands'
SOURCE = ASSETS / 'Zoom_Concept_Reference.png'
DRAFT = ASSETS / 'Zoom_Composite_2x_Draft.png'
MODEL = ROOT / 'Scripts/tools/models/FSRCNN/FSRCNN_x2.pb'
PARTS = [
    ('UpperLeft', (0, 160, 1024, 1184)),
    ('Front', (512, 850, 1536, 1874)),
    ('Right', (1024, 450, 2048, 1474)),
    ('Portal', (1024, 0, 2048, 1024)),
]
FEATHER = 96


def feather_weights(size: int = 1024) -> np.ndarray:
    coord = np.arange(size, dtype=np.float32)
    distance = np.minimum(coord, size - 1 - coord)
    linear = np.clip(distance / FEATHER, 0.0, 1.0)
    smooth = linear * linear * (3.0 - 2.0 * linear)
    return np.minimum(smooth[:, None], smooth[None, :])


def compose(source: np.ndarray, parts: list[np.ndarray]) -> np.ndarray:
    h, w = source.shape[:2]
    assert source.shape == (2048, 2048, 3) and len(parts) == len(PARTS)
    output = np.empty_like(source)
    weight = feather_weights()
    # Limit peak memory by processing strips, not several full float images.
    for sy in range(0, h, 128):
        ey = min(sy + 128, h)
        total = np.zeros((ey - sy, w, 3), dtype=np.float32)
        weights = np.zeros((ey - sy, w), dtype=np.float32)
        for (_, (x0, y0, x1, y1)), image in zip(PARTS, parts):
            assert image.shape == (y1 - y0, x1 - x0, 3) == (1024, 1024, 3)
            top, bottom = max(sy, y0), min(ey, y1)
            if top >= bottom:
                continue
            local = weight[top-y0:bottom-y0]
            total[top-sy:bottom-sy, x0:x1] += image[top-y0:bottom-y0].astype(np.float32) * local[:, :, None]
            weights[top-sy:bottom-sy, x0:x1] += local
        strength = np.clip(weights, 0, 1)[:, :, None]
        average = np.divide(total, weights[:, :, None], out=np.zeros_like(total), where=weights[:, :, None] > 0)
        output[sy:ey] = np.rint(average * strength + source[sy:ey].astype(np.float32) * (1 - strength)).clip(0, 255).astype(np.uint8)
    return output


def upscale_overlapping(image: np.ndarray, model) -> np.ndarray:
    """Limit model memory; retain a 24px halo around each 256px core."""
    h, w = image.shape[:2]
    output = np.empty((h * 2, w * 2, 3), dtype=np.uint8)
    core, halo = 256, 24
    for y in range(0, h, core):
        for x in range(0, w, core):
            x1, y1 = min(x + core, w), min(y + core, h)
            left, top = max(0, x - halo), max(0, y - halo)
            right, bottom = min(w, x1 + halo), min(h, y1 + halo)
            block = cv2.cvtColor(image[top:bottom, left:right], cv2.COLOR_RGB2BGR)
            enlarged = cv2.cvtColor(model.upsample(block), cv2.COLOR_BGR2RGB)
            output[y*2:y1*2, x*2:x1*2] = enlarged[(y-top)*2:(y1-top)*2, (x-left)*2:(x1-left)*2]
    return output


def main() -> None:
    assert sha256(MODEL.read_bytes()).hexdigest() == '366b33f0084c7b3f2bf6724f0a2c77bca94fcec9d7b6d72389d330073b380d5c'
    source = np.asarray(Image.open(SOURCE).convert('RGB'))
    sections = [np.asarray(Image.open(ASSETS / f'Zoom_{name}_Detail_Trial.png').convert('RGB')) for name, _ in PARTS]
    composite = compose(source, sections)
    sr = cv2.dnn_superres.DnnSuperResImpl_create()
    sr.readModel(str(MODEL))
    sr.setModel('fsrcnn', 2)
    del sections, source
    up = upscale_overlapping(composite, sr)
    Image.fromarray(up, 'RGB').save(DRAFT, optimize=True)
    print('Saved non-live composite', up.shape[1], 'x', up.shape[0], '; x2 model-estimated, not native detail')


if __name__ == '__main__':
    main()
