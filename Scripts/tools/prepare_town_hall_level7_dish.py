#!/usr/bin/env python3
"""Separate level 7's rear rooftop dish; backing restoration is approximate."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
a = np.array(Image.open(root/'Concepts/TownHall_Colonial_V2_Level_07_PreDish.png').convert('RGBA'))
assert a.shape == (1199,1312,4)
outline = np.array([(945,254),(947,249),(951,247),(957,247),(965,250),
 (974,255),(982,262),(988,270),(994,277),(1000,275),(1007,270),
 (1012,266),(1015,267),(1016,270),(1014,273),(1005,281),(1003,285),
 (1005,294),(1008,304),(1009,315),(1008,325),(1005,332),(1000,337),
 (993,338),(985,335),(977,329),(969,321),(962,312),(955,302),
 (951,292),(947,282),(944,270),(943,261)],np.int32)
mask = np.zeros(a.shape[:2],np.uint8)
cv2.fillPoly(mask,[outline],255,lineType=cv2.LINE_AA)
piece = a.copy()
piece[:,:,3] = (piece[:,:,3].astype(np.uint16)*mask.astype(np.uint16)//255).astype(np.uint8)
r,g,b = (piece[:,:,i].astype(np.int16) for i in range(3))
piece[(r-g>18)&(b-g>12)] = 0
piece[piece[:,:,3] == 0] = 0
repair = cv2.dilate((mask>0).astype(np.uint8)*255,np.ones((3,3),np.uint8),iterations=2)
# Continue the rear roof's sloping edge across the concealed area instead of
# inpainting a blurry dish-shaped ghost. Its mast and mount remain fixed.
base = a.copy()
yy, xx = np.where(repair > 0)
roof_y = 358.0 + (xx - 1025) * 0.60
sample_y = np.clip(np.rint(yy + (1025 - xx) * 0.60).astype(int), 0, a.shape[0]-1)
base[yy,xx] = a[sample_y,1025]
base[yy[yy < roof_y],xx[yy < roof_y]] = 0
base[base[:,:,3] == 0] = 0
Image.fromarray(base).save(root/'Assets/Buildings/TownHallColonial/TownHall_Level_07.png',optimize=True)
Image.fromarray(piece).crop((938,242,1020,343)).save(root/'Assets/Buildings/TownHallColonial/Effects/Level07_Dish.png',optimize=True)
print('Level 7 rear dish split: 82x101 crop, pivot (970,296); backing requires review.')
