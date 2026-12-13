#!/usr/bin/env python3
"""Remove the magenta matte and make an approximate empty-window base."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
a = np.array(Image.open(root/'Concepts/GoldVault_Space_Level_06.png').convert('RGB'))
r,g,b = [a[:,:,i].astype(np.int16) for i in range(3)]
possible = (r>85)&(b>70)&(g<145)&(r-g>55)&(b-g>40)
_, labels = cv2.connectedComponents(possible.astype('uint8'), connectivity=8)
edge = np.concatenate((labels[0,:],labels[-1,:],labels[:,0],labels[:,-1]))
ids = np.unique(edge); ids = ids[ids != 0]
bg = np.isin(labels, ids)
assert bg.mean() > .25
alpha = np.where(bg, 0, 255).astype('uint8')
near = cv2.dilate(bg.astype('uint8'), np.ones((3,3),np.uint8),iterations=2).astype(bool)&~bg
spill = np.maximum(0,np.minimum(r,b)-g)
alpha[near] = np.minimum(alpha[near],np.clip((150-spill[near])*255/80,0,255).astype('uint8'))
rgba = np.dstack((a,alpha))
# Reduce magenta spill along the silhouette without touching interior pixels.
wide = cv2.dilate(bg.astype('uint8'), np.ones((3,3),np.uint8),iterations=3).astype(bool)&~bg
excess = np.maximum(0, np.minimum(r,b)-g-18)
for c in (0,2):
    adjusted=np.clip(a[:,:,c].astype(np.int16)-excess*.75,0,255).astype('uint8')
    rgba[:,:,c][wide]=adjusted[wide]
rgba[alpha==0]=0
out = root/'Assets/Buildings/GoldVaultSpace'; out.mkdir(parents=True,exist_ok=True)
Image.fromarray(rgba).save(out/'GoldVault_Level_06_Full.png', optimize=True)
# Carefully limit the inpaint to the gold-colored pixels inside the three portholes.
hsv=cv2.cvtColor(a,cv2.COLOR_RGB2HSV)
mask=np.zeros(alpha.shape,np.uint8)
for x1,y1,x2,y2 in [(454,365,481,404),(509,303,545,348),(582,424,623,475)]:
    region=(hsv[y1:y2,x1:x2,0]>15)&(hsv[y1:y2,x1:x2,0]<40)&(hsv[y1:y2,x1:x2,1]>70)&(hsv[y1:y2,x1:x2,2]>95)
    mask[y1:y2,x1:x2]=region.astype('uint8')*255
mask=cv2.dilate(mask,np.ones((3,3),np.uint8),iterations=1)
empty=cv2.inpaint(a,mask,7,cv2.INPAINT_TELEA)
rgba_empty=np.dstack((empty,alpha));rgba_empty[alpha==0]=0
Image.fromarray(rgba_empty).save(out/'GoldVault_Level_06_Empty.png', optimize=True)
print('magenta removed:', round(bg.mean()*100,1),'%; coin mask pixels:',int((mask>0).sum()))
