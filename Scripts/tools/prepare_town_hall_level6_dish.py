#!/usr/bin/env python3
"""Isolate the level 6 forward dish and reconstruct its backing approximately."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
a = np.array(Image.open(root/'Concepts/TownHall_Colonial_V2_Level_06_PreDish.png').convert('RGBA'))
assert a.shape == (1199,1312,4)
# Elliptical rim of the front dish; mast and mounting strut stay stationary.
outline = np.array([(697,387),(705,385),(714,386),(724,390),(733,397),
 (740,405),(745,416),(748,428),(748,440),(746,452),(741,462),
 (735,468),(727,472),(718,473),(708,471),(700,466),(692,458),
 (687,448),(683,436),(682,424),(683,412),(686,402),(691,393)],np.int32)
mask = np.zeros(a.shape[:2],np.uint8)
cv2.fillPoly(mask,[outline],255,lineType=cv2.LINE_AA)
piece = a.copy()
piece[:,:,3] = (piece[:,:,3].astype(np.uint16)*mask.astype(np.uint16)//255).astype(np.uint8)
r,g,b = (piece[:,:,i].astype(np.int16) for i in range(3))
piece[(r-g>18)&(b-g>12)] = 0
piece[piece[:,:,3] == 0] = 0
# Expand the mask slightly to avoid retaining a baked rim. Inpainting cannot
# recover occluded geometry and needs manual in-game inspection.
repair = cv2.dilate((mask>0).astype(np.uint8)*255,np.ones((3,3),np.uint8),iterations=2)
base = np.empty_like(a)
for channel in range(4):
    base[:,:,channel] = cv2.inpaint(a[:,:,channel],repair,4,cv2.INPAINT_TELEA)
base[base[:,:,3] == 0] = 0
Image.fromarray(base).save(root/'Assets/Buildings/TownHallColonial/TownHall_Level_06.png',optimize=True)
Image.fromarray(piece).crop((677,381,753,479)).save(root/'Assets/Buildings/TownHallColonial/Effects/Level06_Dish.png',optimize=True)
print('Level 6 front dish split: 76x98 crop; pivot (712,430); backing is approximate.')
