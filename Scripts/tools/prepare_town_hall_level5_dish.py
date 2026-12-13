#!/usr/bin/env python3
"""Split the small right-hand level 5 dish; inpainting is approximate."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
src = root/'Concepts/TownHall_Colonial_V2_Level_05_PreDish.png'
base_path = root/'Assets/Buildings/TownHallColonial/TownHall_Level_05.png'
piece_path = root/'Assets/Buildings/TownHallColonial/Effects/Level05_Dish.png'
a = np.array(Image.open(src).convert('RGBA'))
assert a.shape == (1199,1312,4)
# Separate the back dish plate but retain its round hinge and pole as a fixed
# foreground. The plate's inner edge is partly hidden by that hinge.
outline = np.array([(850,455),(854,453),(860,453),(867,456),(875,461),
    (881,468),(885,476),(885,488),(884,499),(880,502),(875,503),
    (869,502),(862,499),(861,495),(865,492),(866,487),(864,481),
    (860,477),(855,475),(851,477),(849,472),(849,461)],np.int32)
mask = np.zeros(a.shape[:2],np.uint8)
cv2.fillPoly(mask,[outline],255,lineType=cv2.LINE_AA)
piece = a.copy()
piece[:,:,3] = (piece[:,:,3].astype(np.uint16)*mask.astype(np.uint16)//255).astype(np.uint8)
r,g,b = (piece[:,:,i].astype(np.int16) for i in range(3))
piece[(r-g>18)&(b-g>12)] = 0
piece[piece[:,:,3] == 0] = 0
# The dish interrupts a straight sloping roof edge. Inpainting would recreate
# a ghost of the grey plate, so extend nearby sky/roof samples behind it.
# The fixed circular hinge remains untouched by the plate mask.
base = a.copy()
yy, xx = np.where(mask > 0)
roof_y = 504.0 + (xx - 895) * 0.55
sample_y = np.clip(np.rint(yy + (895 - xx) * 0.55).astype(int), 0, a.shape[0]-1)
base[yy,xx] = a[sample_y,895]
base[yy[yy < roof_y], xx[yy < roof_y]] = 0
base[base[:,:,3] == 0] = 0
Image.fromarray(base).save(base_path,optimize=True)
Image.fromarray(piece).crop((845,449,892,507)).save(piece_path,optimize=True)
print('Level 5 right dish split; 47x58 crop, hinge (855,488). Approximate inpainting requires visual review.')
