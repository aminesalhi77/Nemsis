#!/usr/bin/env python3
"""Key generated magenta-background shop icons for runtime use.

Source files remain untouched in Assets/ShopReferenceSheets/Generated.
Requires Pillow, NumPy and SciPy; run from the repository root.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from write_texture_import import write_import

source_dir = Path('Assets/ShopReferenceSheets/Generated')
out_dir = Path('Assets/UI/ShopKit')
for src in sorted(source_dir.glob('Art_*.png')):
    a = np.asarray(Image.open(src).convert('RGB')).astype(np.int16)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    magenta = (r > 28) & (b > 28) & (r - g > 22) & (b - g > 22) & (np.abs(r - b) < 65)
    seeds = np.zeros(magenta.shape, dtype=bool)
    seeds[0, :] = magenta[0, :]
    seeds[-1, :] = magenta[-1, :]
    seeds[:, 0] |= magenta[:, 0]
    seeds[:, -1] |= magenta[:, -1]
    background = ndimage.binary_propagation(seeds, mask=magenta)
    # Pure chroma can remain trapped inside enclosed gaps in a silhouette.
    background |= (r > 160) & (b > 160) & (g < 55)
    # The thick black outline lets us remove the remaining magenta-contaminated
    # boundary pixels without altering the interior artwork.
    alpha = np.where(background, 0, 255).astype(np.uint8)
    rgba = np.dstack((a.astype(np.uint8), alpha))
    rgba[background, :3] = 0
    image = Image.fromarray(rgba, 'RGBA')
    bbox = image.getbbox()
    if bbox is None:
        raise ValueError(f'Empty icon: {src}')
    image = image.crop(bbox)
    image.thumbnail((480, 480), Image.Resampling.LANCZOS)
    canvas = Image.new('RGBA', (512, 512))
    canvas.alpha_composite(image, ((512 - image.width) // 2, (512 - image.height) // 2))
    target = out_dir / src.name
    canvas.save(target)
    write_import(str(target))
    print(target)
