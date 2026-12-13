#!/usr/bin/env python3
"""Split the upper dish from the prepared level 2 artwork for visual review.
Run prepare_colonial_town_hall.py first, then this script. Source concept remains
in Concepts/; this is an approximate raster split, not a 3D dish model.
"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
source = root/'Concepts/TownHall_Colonial_V2_Level_02_PreDish.png'
base_path = root/'Assets/Buildings/TownHallColonial/TownHall_Level_02.png'
piece_path = root/'Assets/Buildings/TownHallColonial/Effects/Level02_Dish.png'
a = np.array(Image.open(source).convert('RGBA'))
assert a.shape == (1199,1312,4)
# Upper dish outer rim + feed arm; leave the tower and mounting hinge in place.
outline = np.array([(666,195),(673,194),(684,198),(697,207),(704,214),
                    (713,208),(720,211),(719,219),(710,226),(712,234),
                    (716,244),(716,257),(712,264),(704,266),(695,262),
                    (684,257),(676,248),(669,238),(665,226),(663,214),
                    (663,202)],dtype=np.int32)
mask = np.zeros(a.shape[:2],np.uint8)
cv2.fillPoly(mask,[outline],255,lineType=cv2.LINE_AA)
# Extract with the original alpha and trim residual magenta edge spill.
piece = a.copy()
piece[:,:,3] = (piece[:,:,3].astype(np.uint16)*mask.astype(np.uint16)//255).astype(np.uint8)
r,g,b = (piece[:,:,i].astype(np.int16) for i in range(3))
spill = (r-g>18)&(b-g>12)
piece[spill] = 0
piece[piece[:,:,3]==0] = 0
# Remove the old silhouette; transparency here is sky, not solid roof. The
# nearby dark mount remains fixed. Any occluded structural pixels are left for
# manual PC review; this approximation does not reconstruct hidden geometry.
base = a.copy()
base[:,:,3] = (base[:,:,3].astype(np.uint16)*(255-mask.astype(np.uint16))//255).astype(np.uint8)
# Remove pink remnants of the original magenta backing around the separated
# dish and mast, confined to this small sky region.
roi = base[175:275, 650:728]
rr,gg,bb = (roi[:,:,i].astype(np.int16) for i in range(3))
spill_roi = (rr-gg>18) & (bb-gg>12)
roi[spill_roi] = 0
base[base[:,:,3]==0] = 0
Image.fromarray(base).save(base_path,optimize=True)
# Keep a fixed origin and hinge so Sprite2D pivot coordinates remain stable.
box=(660,190,724,270)
cropped = Image.fromarray(piece).crop(box)
# The original magenta matting broke the very fine feed arm. Restore a small
# connected arm between the dish's centre support and its white sensor tip.
from PIL import ImageDraw
arm = Image.new('RGBA', (cropped.width*4, cropped.height*4))
draw = ImageDraw.Draw(arm)
draw.line([(37*4, 29*4), (54*4, 22*4)], fill=(58, 64, 66, 255), width=9)
draw.line([(38*4, 28*4), (53*4, 22*4)], fill=(168, 174, 166, 255), width=4)
arm = arm.resize(cropped.size, Image.Resampling.LANCZOS)
cropped = Image.alpha_composite(cropped, arm)
cropped.save(piece_path,optimize=True)
print('Dish split: rect',box,'hinge in source image (670, 250). Visual inspection required.')
