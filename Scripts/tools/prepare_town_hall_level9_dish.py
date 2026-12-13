#!/usr/bin/env python3
"""Separate the upper left level 9 dish from its approximately repaired base."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
a = np.array(Image.open(root/'Concepts/TownHall_Colonial_V2_Level_09_PreDish.png').convert('RGBA'))
assert a.shape == (1199, 1312, 4)
outline = np.array([(595,270),(596,259),(601,249),(609,238),(616,231),
 (607,220),(604,216),(607,214),(619,225),(627,218),(638,211),(647,208),
 (653,208),(656,213),(656,223),(653,235),(647,247),(639,257),(629,266),
 (618,272),(607,276),(600,276)],np.int32)
mask = np.zeros(a.shape[:2],np.uint8)
cv2.fillPoly(mask,[outline],255,lineType=cv2.LINE_AA)
piece = a.copy()
piece[:,:,3] = (piece[:,:,3].astype(np.uint16)*mask.astype(np.uint16)//255).astype(np.uint8)
piece[piece[:,:,3] == 0] = 0
base = a.copy()
# The dish sits against transparent sky. Leave its fixed pedestal intact.
repair = cv2.dilate((mask > 0).astype(np.uint8), np.ones((5,5),np.uint8), iterations=1)
yy, xx = np.indices(mask.shape)
base[(repair > 0) & (yy < 278)] = 0
# Old signal arcs beside this dish were baked into empty sky.
base[190:230,570:604] = 0
base[base[:,:,3] == 0] = 0
Image.fromarray(base).save(root/'Assets/Buildings/TownHallColonial/TownHall_Level_09.png',optimize=True)
Image.fromarray(piece).crop((592,204,660,280)).save(root/'Assets/Buildings/TownHallColonial/Effects/Level09_Dish.png',optimize=True)
print('Level 9 dish split: sky backing and pivot require visual review.')
