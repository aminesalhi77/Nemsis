#!/usr/bin/env python3
"""Remove edge-connected magenta from generated larva art; outputs 512px RGBA.

Usage: python3 Scripts/tools/key_larva_art.py INPUT.png OUTPUT.png
Edge-connected chroma and enclosed pure-magenta background holes are removed.
Inspect violet details for accidental loss. Inspect the resulting art visually before release.
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

source, dest = map(Path, sys.argv[1:])
im = Image.open(source).convert('RGB')
rgb = np.asarray(im, dtype=np.int16)
r, g, b = (rgb[:, :, i] for i in range(3))
# Magenta backdrop with tolerance for model compression and anti-aliasing.
possible = (r > 145) & (b > 145) & (g < 115) & (r-g > 65) & (b-g > 65)
seed = np.zeros(possible.shape, dtype=bool)
seed[0, :] = possible[0, :]; seed[-1, :] = possible[-1, :]
seed[:, 0] |= possible[:, 0]; seed[:, -1] |= possible[:, -1]
# Also remove enclosed pockets of the same nearly pure background. Restrict
# seeds to large components to protect tiny violet highlights inside artwork.
core = (r > 230) & (b > 220) & (g < 65) & (r-g > 150) & (b-g > 145)
labels, count = ndimage.label(core)
counts = np.bincount(labels.ravel())
large = counts >= 12
large[0] = False
seed |= large[labels]
background = ndimage.binary_propagation(seed, mask=possible)
assert background.mean() > .03, f'No clear magenta background in {source}'
rgba = np.concatenate((rgb.astype(np.uint8), np.where(background, 0, 255).astype(np.uint8)[:, :, None]), axis=2)
# Trim the magenta fringe on the immediately adjacent antialiased edge only.
edge = ndimage.binary_dilation(background, iterations=2) & ~background
spill = np.maximum(0, np.minimum(r, b) - np.maximum(g, 0))
alpha = np.clip((190 - spill) * 255 / 90, 0, 255).astype(np.uint8)
rgba[:, :, 3][edge] = np.minimum(rgba[:, :, 3][edge], alpha[edge])
# Suppress magenta reflected into the edge pixels, without altering purple
# regions enclosed within the subject.
near = ndimage.binary_dilation(background, iterations=4) & ~background
excess = np.maximum(0, np.minimum(r, b) - g - 20)
for channel in (0, 2):
    adjusted = np.maximum(0, rgb[:, :, channel] - excess * .75).astype(np.uint8)
    rgba[:, :, channel][near] = adjusted[near]
image = Image.fromarray(rgba, 'RGBA')
bounds = image.getchannel('A').getbbox()
assert bounds is not None
image = image.crop(bounds)
image.thumbnail((480, 480), Image.Resampling.LANCZOS)
canvas = Image.new('RGBA', (512, 512))
canvas.alpha_composite(image, ((512-image.width)//2, (512-image.height)//2))
dest.parent.mkdir(parents=True, exist_ok=True)
canvas.save(dest, optimize=True)
print(f'{source.name}: removed {background.mean():.0%}; {dest}')
