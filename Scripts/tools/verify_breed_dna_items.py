#!/usr/bin/env python3
"""Asset and metadata checks; no UI, Godot import or semantic visual proof."""
from pathlib import Path
from PIL import Image
import numpy as np
root = Path(__file__).resolve().parents[2]
s = (root / 'Scripts/World/BreedDnaItems.gd').read_text()
for amount in (1, 10, 50, 100):
    tag = f'{amount:02}'
    rel = f'Assets/Items/BreedDNA/BreedDNA_{tag}.png'
    assert f'"breed_dna_{tag}"' in s and f'"gain": {amount},' in s and rel in s
    a = np.asarray(Image.open(root / rel).convert('RGBA'))
    assert a.shape == (512,512,4)
    alpha = a[:,:,3]
    assert np.all(alpha[0] == 0) and np.all(alpha[-1] == 0) and np.all(alpha[:,0] == 0) and np.all(alpha[:,-1] == 0)
    assert .08 < (alpha > 0).mean() < .8
    rgb = a[:,:,:3].astype('int16')
    magenta = (alpha > 100) & (rgb[:,:,0] > 150) & (rgb[:,:,2] > 140) & (rgb[:,:,1] < 80) & (rgb[:,:,0]-rgb[:,:,1] > 65)
    assert magenta.sum() < 10, (amount, int(magenta.sum()))
    assert (alpha[200:300,200:300] == 255).mean() > .85
print('PASS: four DNA item definitions and alpha assets (offline only; glass/edges require visual review).')
