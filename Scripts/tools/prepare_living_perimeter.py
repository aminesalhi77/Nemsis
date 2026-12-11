#!/usr/bin/env python3
"""Key generated magenta perimeter sprites without runtime chroma shaders."""
from pathlib import Path
import numpy as np
from PIL import Image
from write_texture_import import write_import

for name in ('Env_Portal_Arch', 'Env_Floating_Rock', 'Env_Crystal_Cluster', 'Env_Waterfall_Static'):
    source = Path('Assets/Environment/Source/Living') / f'{name}.png'
    dest = Path('Assets/Environment/Decorations/Living') / f'{name}.png'
    rgb = np.asarray(Image.open(source).convert('RGB')).astype(np.int16)
    r, g, b = (rgb[:, :, i] for i in range(3))
    # Also remove magenta inside the arch aperture, which is not edge-connected.
    background = (r > 155) & (b > 155) & (g < 90) & (abs(r - b) < 80)
    rgba = np.dstack((rgb.astype('uint8'), np.where(background, 0, 255).astype('uint8')))
    rgba[background, :3] = 0
    image = Image.fromarray(rgba, 'RGBA')
    bbox = image.getbbox()
    if not bbox:
        raise ValueError(f'Empty art: {source}')
    image = image.crop(bbox)
    image.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
    dest.parent.mkdir(parents=True, exist_ok=True)
    image.save(dest)
    write_import(str(dest))
