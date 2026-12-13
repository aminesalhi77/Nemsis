#!/usr/bin/env python3
"""Prepare the approved level 6 mine; matte and drill backing are approximations."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
a = np.array(Image.open(root/'Concepts/GoldMine_Space_Level_06.png').convert('RGB'),dtype=np.int16)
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
# The generator painted pink smoke over the magenta. Remove only the sky
# directly above the stacks; replace with actual animated smoke in the scene.
rgba[0:65,700:756]=0
rgba[0:35,763:814]=0
rgba[70:121,870:898]=0
# Separate two exposed tips. Inpainting and matte edges are approximate.
left=np.array([(184,415),(195,420),(212,427),(231,433),(236,438),
 (232,449),(224,460),(218,473),(212,486),(205,499),(199,512),
 (192,525),(183,537),(172,549),(150,563),(155,543),(160,528),
 (165,512),(171,496),(176,481),(180,466),(185,452),(182,440)],np.int32)
right=left.copy();right[:,0]=1408-right[:,0];right[:,1]+=8
base=rgba.copy()
for name,outline,crop in [('Left',left,(139,406,246,574)),('Right',right,(1162,414,1274,584))]:
 mask=np.zeros(alpha.shape,np.uint8);cv2.fillPoly(mask,[outline],255,lineType=cv2.LINE_AA)
 mask=cv2.dilate(mask,np.ones((9,9),np.uint8),iterations=1)
 piece=rgba.copy();piece[:,:,3]=(piece[:,:,3].astype(np.uint16)*mask.astype(np.uint16)//255).astype(np.uint8)
 piece[piece[:,:,3]==0]=0
 repair=cv2.dilate((mask>0).astype(np.uint8),np.ones((3,3),np.uint8),iterations=1)*255
 base[:,:,:3]=cv2.inpaint(base[:,:,:3],repair,5,cv2.INPAINT_TELEA)
 base[:,:,3]=cv2.inpaint(base[:,:,3],repair,5,cv2.INPAINT_TELEA)
 Image.fromarray(piece).crop(crop).save(root/f'Assets/Buildings/GoldMineSpace/Effects/Level06_Drill{name}.png',optimize=True)
base[base[:,:,3]==0]=0
out=root/'Assets/Buildings/GoldMineSpace/GoldMine_Level_06.png'
Image.fromarray(base).save(out,optimize=True)
print('Background removed:',round(bg.mean()*100,1),'%; visual inspection required')
