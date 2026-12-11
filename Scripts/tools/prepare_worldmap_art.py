#!/usr/bin/env python3
"""Key the magenta world-map sources to transparent runtime PNGs."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from write_texture_import import write_import

files = [(Path('Assets/Environment/Source') / f'Env_{n}.png', Path('Assets/Environment/Decorations') / f'Env_{n}.png') for n in ('Waterfall_Base', 'Crystal_Cluster', 'Stone_Steps', 'Dirt_Path')]
files += [(Path('Assets/UI/WorldMap/Source/UI_BattleButton_Gold.png'), Path('Assets/UI/WorldMap/UI_BattleButton_Gold.png'))]
for source, dest in files:
    pixels = np.asarray(Image.open(source).convert('RGB')).astype(np.int16)
    r, g, b = (pixels[:, :, i] for i in range(3))
    chroma = (r > 28) & (b > 28) & (r-g > 22) & (b-g > 22) & (np.abs(r-b) < 65)
    seed = np.zeros(chroma.shape, dtype=bool)
    seed[0, :], seed[-1, :] = chroma[0, :], chroma[-1, :]
    seed[:, 0] |= chroma[:, 0]
    seed[:, -1] |= chroma[:, -1]
    bg = ndimage.binary_propagation(seed, mask=chroma)
    bg |= (r > 160) & (b > 160) & (g < 55)
    alpha = np.where(bg, 0, 255).astype(np.uint8)
    rgba = np.dstack((pixels.astype(np.uint8), alpha))
    rgba[bg, :3] = 0
    image = Image.fromarray(rgba, 'RGBA')
    bbox = image.getbbox()
    if not bbox:
        raise ValueError(f'Empty image: {source}')
    image = image.crop(bbox)
    image.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
    dest.parent.mkdir(parents=True, exist_ok=True)
    image.save(dest)
    write_import(str(dest))
    print(dest, image.size)
