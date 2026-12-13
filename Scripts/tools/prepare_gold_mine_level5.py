#!/usr/bin/env python3
"""Prepare the approved level 5 mine; matte and drill backing are approximations."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
a = np.array(Image.open(root/'Concepts/GoldMine_Space_Level_05.png').convert('RGB'),dtype=np.int16)
r,g,b=(a[:,:,i] for i in range(3))
possible=(r>85)&(b>70)&(g<145)&(r-g>55)&(b-g>40)
_, labels = cv2.connectedComponents(possible.astype(np.uint8), connectivity=8)
seed=np.zeros(possible.shape,bool);seed[0,:]=possible[0,:];seed[-1,:]=possible[-1,:];seed[:,0]|=possible[:,0];seed[:,-1]|=possible[:,-1]
ids=np.unique(labels[seed]);ids=ids[ids!=0]
# The machine's frame encloses disconnected magenta sky.
core=(r>165)&(b>120)&(g<85)&(r-g>100)&(b-g>65)
ids=np.unique(np.r_[ids,np.unique(labels[core])]);ids=ids[ids!=0]
bg=np.isin(labels,ids)
assert bg.mean()>.25
alpha=np.where(bg,0,255).astype(np.uint8)
edge=cv2.dilate(bg.astype(np.uint8),np.ones((3,3),np.uint8),iterations=2).astype(bool)&~bg
spill=np.maximum(0,np.minimum(r,b)-g)
alpha[edge]=np.minimum(alpha[edge],np.clip((150-spill[edge])*255/80,0,255).astype(np.uint8))
rgba=np.dstack((a.astype(np.uint8),alpha));near=cv2.dilate(bg.astype(np.uint8),np.ones((3,3),np.uint8),iterations=3).astype(bool)&~bg
excess=np.maximum(0,np.minimum(r,b)-g-18)
for c in (0,2):
 adj=np.clip(a[:,:,c]-excess*.75,0,255).astype(np.uint8);rgba[:,:,c][near]=adj[near]
rgba[alpha==0]=0
# Extract the exposed lower drill, preserving the overhead ring. Background
# is inpainted; the repair and cutout edge need visual review.
outline=np.array([(639,420),(648,424),(658,427),(669,429),(681,429),
 (694,426),(706,422),(713,420),(711,429),(706,438),(702,448),
 (700,458),(696,470),(691,480),(684,487),(675,491),(667,489),
 (660,482),(655,472),(651,460),(648,450),(645,440),(641,432)],np.int32)
mask=np.zeros(alpha.shape,np.uint8);cv2.fillPoly(mask,[outline],255,lineType=cv2.LINE_AA)
piece=rgba.copy();piece[:,:,3]=(piece[:,:,3].astype(np.uint16)*mask.astype(np.uint16)//255).astype(np.uint8)
piece[piece[:,:,3]==0]=0
repair=cv2.dilate((mask>0).astype(np.uint8),np.ones((3,3),np.uint8),iterations=1)*255
base=rgba.copy();base[:,:,:3]=cv2.inpaint(rgba[:,:,:3],repair,5,cv2.INPAINT_TELEA)
base[:,:,3]=cv2.inpaint(rgba[:,:,3],repair,5,cv2.INPAINT_TELEA);base[base[:,:,3]==0]=0
Image.fromarray(piece).crop((635,417,717,496)).save(root/'Assets/Buildings/GoldMineSpace/Effects/Level05_Drill.png',optimize=True)
out=root/'Assets/Buildings/GoldMineSpace/GoldMine_Level_05.png'
Image.fromarray(base).save(out,optimize=True)
print('Background removed:',round(bg.mean()*100,1),'%; visual inspection required')
