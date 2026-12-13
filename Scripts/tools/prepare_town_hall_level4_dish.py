#!/usr/bin/env python3
"""Split and approximately repair the level 4 right dish; visual review needed."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
src = root/'Concepts/TownHall_Colonial_V2_Level_04_PreDish.png'
base_path = root/'Assets/Buildings/TownHallColonial/TownHall_Level_04.png'
piece_path = root/'Assets/Buildings/TownHallColonial/Effects/Level04_Dish.png'
a = np.array(Image.open(src).convert('RGBA'))
assert a.shape == (1199,1312,4)
outline = np.array([(758,351),(760,340),(765,334),(774,332),(784,335),
    (793,340),(800,347),(803,354),(812,348),(816,346),(819,348),
    (820,352),(818,355),(807,363),(812,374),(816,386),(816,396),
    (812,402),(806,405),(798,405),(789,402),(779,397),(770,390),
    (764,381),(760,370),(757,359)],np.int32)
mask = np.zeros(a.shape[:2],np.uint8)
cv2.fillPoly(mask,[outline],255,lineType=cv2.LINE_AA)
piece = a.copy()
piece[:,:,3] = (piece[:,:,3].astype(np.uint16)*mask.astype(np.uint16)//255).astype(np.uint8)
r,g,b = (piece[:,:,i].astype(np.int16) for i in range(3))
piece[(r-g>18)&(b-g>12)] = 0
piece[piece[:,:,3] == 0] = 0
# Approximate roof and sky behind the dish using surrounding RGB and alpha.
# Inpaint per channel; it cannot recover original occluded details.
repair_mask = (mask > 0).astype(np.uint8)*255
base = np.empty_like(a)
for channel in range(4):
    base[:,:,channel] = cv2.inpaint(a[:,:,channel],repair_mask,3,cv2.INPAINT_TELEA)
base[base[:,:,3] == 0] = 0
Image.fromarray(base).save(base_path,optimize=True)
Image.fromarray(piece).crop((752,327,825,412)).save(piece_path,optimize=True)
print('Level 4 right dish split; 73x85 crop, hinge (760, 385). Approximate inpaint requires PC review.')
