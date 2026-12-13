#!/usr/bin/env python3
"""Separate level 8 dish and remove exterior baked signal marks; approximate."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
a = np.array(Image.open(root/'Concepts/TownHall_Colonial_V2_Level_08_PreDish.png').convert('RGBA'))
assert a.shape == (1199,1312,4)
# Trace the existing parabolic dish and its feed, leaving the base mount behind.
outline = np.array([(573,216),(579,208),(586,203),(597,200),(607,200),
 (618,203),(627,208),(635,216),(641,226),(644,236),(646,247),
 (645,258),(642,269),(636,278),(628,285),(619,290),(608,293),
 (598,293),(587,290),(579,286),(573,279),(569,269),(568,259),
 (568,248),(569,237),(570,226)],np.int32)
mask = np.zeros(a.shape[:2],np.uint8)
cv2.fillPoly(mask,[outline],255,lineType=cv2.LINE_AA)
piece = a.copy()
piece[:,:,3] = (piece[:,:,3].astype(np.uint16)*mask.astype(np.uint16)//255).astype(np.uint8)
r,g,b = (piece[:,:,i].astype(np.int16) for i in range(3))
piece[(r-g>18)&(b-g>12)] = 0
piece[piece[:,:,3] == 0] = 0
base = a.copy()
# Exterior signal rings were flattened into the sky. Preserve the central mast,
# base and solar panels; accents baked directly on hardware cannot be separated
# exactly and remain part of the art.
keep = np.zeros(a.shape[:2],np.uint8)
cv2.fillPoly(keep,[np.array([(643,157),(665,157),(680,176),(693,190),(705,211),
 (713,245),(711,279),(703,301),(690,325),(631,325),(625,303),(630,279),
 (637,263),(640,232),(640,198)],np.int32),
 np.array([(655,169),(676,166),(699,177),(720,194),(742,205),(753,222),
 (774,278),(754,281),(734,270),(709,255),(685,241),(670,226)],np.int32),
 outline],255,lineType=cv2.LINE_AA)
roi = np.zeros(a.shape[:2],bool); roi[120:326,520:780] = True
base[roi & (keep == 0)] = 0
# All real mast hardware begins below y=170; these are free-standing signal
# marks in the sky, not part of the silhouette.
base[120:170,520:780] = 0
# Behind the upper and outer part of the dish is open sky. For the few pixels
# at the lower-right mount, retain the fixed support rather than cutting it out.
remove = mask > 0
Y,X = np.indices(mask.shape)
remove &= ~((X >= 637) & (Y >= 280))
base[remove] = 0
# Antialiased magenta speckles around the exterior are not part of the effect.
rr,gg,bb = (base[:,:,i].astype(np.int16) for i in range(3))
noise = roi & (rr-gg>22) & (bb-gg>14)
base[noise] = 0
base[base[:,:,3] == 0] = 0
Image.fromarray(base).save(root/'Assets/Buildings/TownHallColonial/TownHall_Level_08.png',optimize=True)
Image.fromarray(piece).crop((563,195,651,299)).save(root/'Assets/Buildings/TownHallColonial/Effects/Level08_Dish.png',optimize=True)
print('Level 8 dish split and exterior signal removal; baked highlights on hardware remain. Review required.')
