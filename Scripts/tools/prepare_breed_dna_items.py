#!/usr/bin/env python3
"""Prepare alpha item icons from local magenta edits; inspect glass and edges."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
out = root / 'Assets/Items/BreedDNA'
out.mkdir(parents=True, exist_ok=True)
for amount in (1, 10, 50, 100):
    label = f'{amount:02}'
    a = np.asarray(Image.open(root / f'Concepts/Breed_DNA_{label}_Magenta.png').convert('RGB'))
    r, g, b = (a[:,:,i].astype(np.int16) for i in range(3))
    bg = (r>100) & (b>85) & (g<135) & (r-g>65) & (b-g>50)
    assert bg.mean() > .4
    alpha = np.where(bg, 0, 255).astype('uint8')
    near = cv2.dilate(bg.astype('uint8'), np.ones((3,3), np.uint8), iterations=2).astype(bool) & ~bg
    spill = np.maximum(0, np.minimum(r,b)-g)
    alpha[near] = np.minimum(alpha[near], np.clip((145-spill[near])*255/75,0,255).astype('uint8'))
    # Glass is not a chroma-key background: generated edits may tint or key
    # through it. Restore conservative interior polygons from the approved
    # source, preserving its intentionally dark glass behind the engraving.
    interior = {
        1: [(600,260), (805,260), (805,580), (600,580)],
        50: [(565,240), (842,240), (842,600), (565,600)],
        100: [(650,230), (850,270), (800,545), (590,505)],
    }
    original = np.asarray(Image.open(root / f'Concepts/Breed_DNA_{label}.png').convert('RGB'))
    assert original.shape == a.shape
    # Use original pixels throughout the extracted silhouette to remove color
    # contamination reflected into transparent glass by the magenta edit.
    a = original.copy()
    if amount in interior:
        mask = np.zeros(alpha.shape, np.uint8)
        cv2.fillPoly(mask, [np.array(interior[amount], np.int32)], 1)
        alpha[mask != 0] = 255
    rgba = np.dstack((a, alpha))
    rgba[alpha==0] = 0
    img = Image.fromarray(rgba, 'RGBA')
    bounds = img.getbbox()
    assert bounds and bounds[0] > 0 and bounds[1] > 0 and bounds[2] < img.width and bounds[3] < img.height
    img = img.crop(bounds)
    img.thumbnail((460,460), Image.Resampling.LANCZOS)
    canvas = Image.new('RGBA', (512,512))
    canvas.alpha_composite(img, ((512-img.width)//2, (512-img.height)//2))
    canvas.save(out / f'BreedDNA_{label}.png', optimize=True)
    print(f'{amount}%: keyed {bg.mean():.1%}; content {bounds}')
