#!/usr/bin/env python3
"""Extract provisional breeder art from local magenta working copies.

The Concepts inputs are local, not committed. Inspect output visually; this
heuristic cannot establish that all holes, edges and hardware are correct.
"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
out = root / 'Assets/Buildings/Breeder'
out.mkdir(parents=True, exist_ok=True)
for level in range(1, 4):
    a = np.array(Image.open(root / f'Concepts/Breeding_Station_Level_{level:02}_Magenta.png').convert('RGB'))
    r, g, b = (a[:, :, i].astype(np.int16) for i in range(3))
    # No intended magenta is present in the station; also remove isolated
    # magenta visible through openings in the level 3 support structure.
    magenta = (r > 100) & (b > 85) & (g < 135) & (r-g > 65) & (b-g > 50)
    assert magenta.mean() > .25
    alpha = np.where(magenta, 0, 255).astype(np.uint8)
    near = cv2.dilate(magenta.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=2).astype(bool) & ~magenta
    spill = np.maximum(0, np.minimum(r, b) - g)
    alpha[near] = np.minimum(alpha[near], np.clip((145-spill[near])*255/75, 0, 255).astype(np.uint8))
    rgba = np.dstack((a, alpha))
    rgba[alpha == 0] = 0
    Image.fromarray(rgba).save(out / f'Breeder_Level_{level:02}.png', optimize=True)
    print(f'Level {level}: removed {magenta.mean():.1%} keyed background')
