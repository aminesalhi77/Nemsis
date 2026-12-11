#!/usr/bin/env python3
"""Prepare keyed particle sprites, the authored island and nebula without Godot."""
from pathlib import Path
import numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw
from write_texture_import import write_import

root = Path(__file__).resolve().parents[2]

def save(image, relative):
    path = root / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path)
    write_import(relative)

# Draw deterministic, tiny particle source art on the requested magenta key.
star = Image.new('RGB', (8, 8), '#ff00ff')
p = star.load()
for x, y in [(3, 1), (3, 2), (1, 3), (2, 3), (3, 3), (4, 3), (5, 3), (3, 4), (3, 5)]:
    p[x, y] = (255, 255, 255)
save(star, 'Assets/Environment/Source/Star_Particle_Source.png')
drop = Image.new('RGB', (8, 24), '#ff00ff')
draw = ImageDraw.Draw(drop)
draw.polygon([(4, 0), (6, 9), (6, 19), (5, 23), (3, 23), (2, 19), (2, 9)], fill='#bafaff')
draw.line([(4, 3), (4, 18)], fill='white', width=1)
save(drop, 'Assets/Environment/Source/Water_Droplet_Source.png')
for image, path in [(star, 'Assets/Environment/Particles/Star_Particle.png'), (drop, 'Assets/Environment/Particles/Water_Droplet.png')]:
    image = image.convert('RGBA')
    pixels = np.array(image)
    bg = (pixels[:, :, 0] == 255) & (pixels[:, :, 1] == 0) & (pixels[:, :, 2] == 255)
    pixels[bg] = (0, 0, 0, 0)
    save(Image.fromarray(pixels), path)

# Keep original dimensions: the Godot grass alignment constants refer to pixels.
pixels = np.asarray(Image.open(root / 'Assets/Environment/Source/NewLushIsland_Source.png').convert('RGB')).astype(np.int16)
r, g, b = (pixels[:, :, i] for i in range(3))
mask = (r > 40) & (b > 40) & (r - g > 28) & (b - g > 28) & (abs(r - b) < 70)
seed = np.zeros(mask.shape, bool)
seed[0, :], seed[-1, :] = mask[0, :], mask[-1, :]
seed[:, 0] |= mask[:, 0]
seed[:, -1] |= mask[:, -1]
bg = ndimage.binary_propagation(seed, mask=mask)
rgba = np.dstack((pixels.astype('uint8'), np.where(bg, 0, 255).astype('uint8')))
rgba[bg, :3] = 0
save(Image.fromarray(rgba), 'Assets/Environment/NewLushIsland.png')

# Remove the generation's vertical bars at either edge. Runtime mirrored UVs
# make the remaining image continuous at the wrap points.
nebula = Image.open(root / 'Assets/Environment/Source/Space_Nebula_Source.png').convert('RGB')
w, h = nebula.size
nebula = nebula.crop((int(w * .125), 0, int(w * .875), h))
save(nebula, 'Assets/Environment/Space_Nebula.png')
