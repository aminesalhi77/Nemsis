#!/usr/bin/env python3
"""Prepare the approved level 10 mine; matte preparation are approximations."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
a = np.array(Image.open(root/'Concepts/GoldMine_Space_Level_10.png').convert('RGB'),dtype=np.int16)
r,g,b=(a[:,:,i] for i in range(3))
possible=(r>85)&(b>70)&(g<145)&(r-g>55)&(b-g>40)
_, labels = cv2.connectedComponents(possible.astype(np.uint8), connectivity=8)
seed=np.zeros(possible.shape,bool);seed[0,:]=possible[0,:];seed[-1,:]=possible[-1,:];seed[:,0]|=possible[:,0];seed[:,-1]|=possible[:,-1]
ids=np.unique(labels[seed]);ids=ids[ids!=0]
# The machine's frame encloses disconnected magenta sky.
core=(r>125)&(b>80)&(g<105)&(r-g>55)&(b-g>35)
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
# Remove dark magenta edge specks around the exposed head only. This is a
# limited matte cleanup; the rest still requires visual edge inspection.
rr,gg,bb=(rgba[:,:,i].astype(np.int16) for i in range(3))
near=cv2.dilate((rgba[:,:,3]==0).astype(np.uint8),np.ones((3,3),np.uint8),iterations=3).astype(bool)
roi=np.zeros(alpha.shape,bool);roi[655:755,390:520]=True
speck=roi & near & (rr-gg>18) & (bb-gg>10)
rgba[speck]=0
# The lower head is isolated against sky. Cut at the housing seam and leave
# empty sky behind it, avoiding a blurred inpainted silhouette.
piece=Image.fromarray(rgba).crop((400,672,514,754))
base=rgba.copy();base[672:754,400:514]=0
piece.save(root/'Assets/Buildings/GoldMineSpace/Effects/Level10_Cutter.png',optimize=True)
out=root/'Assets/Buildings/GoldMineSpace/GoldMine_Level_10.png'
Image.fromarray(base).save(out,optimize=True)
print('Background removed:',round(bg.mean()*100,1),'%; visual inspection required')
