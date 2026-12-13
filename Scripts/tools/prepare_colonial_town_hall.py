#!/usr/bin/env python3
"""Prepare magenta-backed concepts for review; edge mattes are approximate.

Usage: python Scripts/tools/prepare_colonial_town_hall.py
Original concept images stay in Concepts/ and are not distributed by this tool.
"""
from pathlib import Path
import numpy as np
from PIL import Image
import cv2

root = Path(__file__).resolve().parents[2]
dest = root / 'Assets/Buildings/TownHallColonial'
dest.mkdir(parents=True, exist_ok=True)
for level in range(1, 11):
    source = root / f'Concepts/TownHall_Colonial_V2_Level_{level:02}.png'
    rgb = np.array(Image.open(source).convert('RGB'), dtype=np.int16)
    r,g,b = (rgb[:,:,i] for i in range(3))
    # Edge-connected magenta, including darker magenta cast shadows. Small
    # colour deviations in the buildings are retained as far as possible.
    possible = (r > 70) & (b > 70) & (g < 125) & (r-g > 45) & (b-g > 45)
    seed = np.zeros(possible.shape, dtype=bool)
    seed[0,:] = possible[0,:]; seed[-1,:] = possible[-1,:]
    seed[:,0] |= possible[:,0]; seed[:,-1] |= possible[:,-1]
    count, labels = cv2.connectedComponents(possible.astype(np.uint8), connectivity=8)
    border = np.unique(labels[seed])
    border = border[border != 0]
    # Also seed isolated pockets of unambiguous hot-magenta behind antennas.
    core = (r > 180) & (b > 180) & (g < 70) & (r-g > 110) & (b-g > 110)
    enclosed = np.unique(labels[core])
    bg = np.isin(labels, np.concatenate((border, enclosed[enclosed != 0])))
    assert bg.mean() > .15, f'No suitable magenta backdrop: {source}'
    alpha = np.where(bg, 0, 255).astype(np.uint8)
    edge = cv2.dilate(bg.astype(np.uint8), np.ones((3,3),np.uint8), iterations=2).astype(bool) & ~bg
    spill = np.maximum(0, np.minimum(r,b) - g)
    alpha[edge] = np.minimum(alpha[edge], np.clip((150-spill[edge])*255/80, 0, 255).astype(np.uint8))
    rgba = np.dstack((rgb.astype(np.uint8), alpha))
    near = cv2.dilate(bg.astype(np.uint8), np.ones((3,3),np.uint8), iterations=3).astype(bool) & ~bg
    excess = np.maximum(0, np.minimum(r,b)-g-18)
    for channel in (0,2):
        adjusted = np.clip(rgb[:,:,channel]-excess*.75,0,255).astype(np.uint8)
        rgba[:,:,channel][near] = adjusted[near]
    rgba[alpha == 0] = 0
    cut = Image.fromarray(rgba, 'RGBA')
    box = cut.getchannel('A').getbbox()
    assert box
    cut = cut.crop(box)
    ratio = min(1005 / cut.width, 1026 / cut.height)
    cut = cut.resize((max(1, round(cut.width * ratio)), max(1, round(cut.height * ratio))), Image.Resampling.LANCZOS)
    canvas = Image.new('RGBA', (1312,1199))
    canvas.alpha_composite(cut, ((1312-cut.width)//2, 1158-cut.height))
    out = dest / f'TownHall_Level_{level:02}.png'
    canvas.save(out, optimize=True)
    if level in (2, 4, 5, 6, 7, 8, 9):
        canvas.save(root / f"Concepts/TownHall_Colonial_V2_Level_{level:02}_PreDish.png", optimize=True)
    print(level, 'removed', round(bg.mean()*100,1), '%', 'bounds', canvas.getchannel('A').getbbox())

# Restore the separate animated dishes after re-preparing the base images.
import subprocess
import sys
for level in (2, 4, 5, 6, 7, 8, 9):
    subprocess.run([sys.executable, str(root / f'Scripts/tools/prepare_town_hall_level{level}_dish.py')], check=True)
