#!/usr/bin/env python3
"""Prepare provisional visual assets, offline; never modifies gameplay or saves.

Requires Pillow and NumPy. Green matte is keyed by green excess rather than hue
alone to protect the comparatively muted green grass. This is not an automatic
quality guarantee: the source island is clipped and has a painted portal.
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'Assets/Environment/Source/FloatingIslands'
OUT = ROOT / 'Assets/Environment/FloatingIslands'


def clean_transparent_rgb(rgba: np.ndarray, iterations: int = 8) -> np.ndarray:
    """Extend edge colors into invisible pixels without changing alpha.

    Fully transparent matte RGB must not remain green: texture filtering can
    blend it back into the visible edge. Remaining distant pixels become black.
    This is an offline approximation, not a substitute for visual inspection.
    """
    rgb = rgba[:, :, :3].copy()
    known = rgba[:, :, 3] > 0
    rgb[~known] = 0
    for _ in range(iterations):
        color_sum = np.zeros(rgb.shape, dtype=np.uint16)
        count = np.zeros(known.shape, dtype=np.uint8)
        # Copy neighboring known colors into the next transparent ring.
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            src_y = slice(max(0, -dy), min(known.shape[0], known.shape[0] - dy))
            src_x = slice(max(0, -dx), min(known.shape[1], known.shape[1] - dx))
            dst_y = slice(max(0, dy), min(known.shape[0], known.shape[0] + dy))
            dst_x = slice(max(0, dx), min(known.shape[1], known.shape[1] + dx))
            valid = known[src_y, src_x]
            count[dst_y, dst_x] += valid
            color_sum[dst_y, dst_x] += rgb[src_y, src_x].astype(np.uint16) * valid[:, :, None]
        fill = (~known) & (count > 0)
        if not fill.any():
            break
        rgb[fill] = (color_sum[fill] // count[fill, None]).astype(np.uint8)
        known[fill] = True
    # Only invisible pixels are adjusted here. Suppress residual saturated
    # green inherited from edge pixels while leaving visible grass untouched.
    hidden = rgba[:, :, 3] == 0
    red = rgb[:, :, 0].astype(np.int16)
    green = rgb[:, :, 1].astype(np.int16)
    blue = rgb[:, :, 2].astype(np.int16)
    limit = np.maximum(red, blue) + 25
    rgb[:, :, 1] = np.where(hidden & (green > 120) & (green > limit), limit, green).astype(np.uint8)
    result = rgba.copy()
    result[:, :, :3] = rgb
    return result


def key_green(name: str, output: str, crop: bool = False) -> None:
    image = Image.open(SOURCE / name).convert('RGB')
    rgb = np.asarray(image, dtype=np.float32)
    red, green, blue = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    excess = green - np.maximum(red, blue)
    # Soft transition on chroma-dominant edge pixels, while ordinary grass
    # remains opaque. Pixels in dim areas cannot be identified as the matte.
    matte = np.clip((excess - 45.0) / 40.0, 0.0, 1.0) * np.clip((green - 120.0) / 30.0, 0.0, 1.0)
    alpha = np.rint((1.0 - matte) * 255.0).astype(np.uint8)
    # Reduce green contamination only where the key made pixels translucent.
    rgb[:, :, 1] = np.where((alpha > 0) & (alpha < 255), np.minimum(green, np.maximum(red, blue) + 25.0), green)
    rgba = np.dstack((np.clip(rgb, 0, 255).astype(np.uint8), alpha))
    result = Image.fromarray(clean_transparent_rgb(rgba), 'RGBA')
    if crop:
        bounds = result.getchannel('A').getbbox()
        if bounds is None:
            raise ValueError(f'{name}: no visible foreground remains')
        left, top, right, bottom = bounds
        padding = 12
        result = result.crop((max(0, left - padding), max(0, top - padding), min(image.width, right + padding), min(image.height, bottom + padding)))
    result.save(OUT / output, optimize=True)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    key_green('Islands_Source.png', 'Islands_Draft.png')
    key_green('Islands_Uncropped_Candidate.png', 'Islands_Uncropped_Candidate.png')
    key_green('Spaceship_Source.png', 'Spaceship.png', crop=True)
    with Image.open(SOURCE / 'Space_Background_Source.png') as bg:
        bg.convert('RGB').save(OUT / 'Space_Background.png', optimize=True)


if __name__ == '__main__':
    main()
