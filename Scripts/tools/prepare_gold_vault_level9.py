#!/usr/bin/env python3
"""Matte original full art and generated empty-glass edit; inspect seams in game."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parents[2]
out=root/'Assets/Buildings/GoldVaultSpace';out.mkdir(parents=True,exist_ok=True)
for label, name in [('Full','GoldVault_Space_Level_10.png'),('Empty','GoldVault_Space_Level_09_Empty_Reference.png')]:
    a=np.array(Image.open(root/'Concepts'/name).convert('RGB'))
    assert a.shape == (768,1408,3)
    r,g,b=[a[:,:,i].astype(np.int16) for i in range(3)]
    possible=(r>85)&(b>70)&(g<145)&(r-g>55)&(b-g>40)
    _,labels=cv2.connectedComponents(possible.astype('uint8'),connectivity=8)
    ids=np.unique(np.concatenate((labels[0,:],labels[-1,:],labels[:,0],labels[:,-1])));ids=ids[ids!=0]
    bg=np.isin(labels,ids); assert bg.mean()>.25
    alpha=np.where(bg,0,255).astype('uint8')
    near=cv2.dilate(bg.astype('uint8'),np.ones((3,3),np.uint8),iterations=2).astype(bool)&~bg
    spill=np.maximum(0,np.minimum(r,b)-g)
    alpha[near]=np.minimum(alpha[near],np.clip((150-spill[near])*255/80,0,255).astype('uint8'))
    rgba=np.dstack((a,alpha));rgba[alpha==0]=0
    Image.fromarray(rgba).save(out/f'GoldVault_Level_09_{label}.png',optimize=True)
    print(label,'magenta removed:',round(bg.mean()*100,1),'%')

# Extract gold-coloured detail within the seven storage windows only.
full=np.array(Image.open(out/'GoldVault_Level_09_Full.png').convert('RGBA'))
hsv=cv2.cvtColor(full[:,:,:3],cv2.COLOR_RGB2HSV)
mask=np.zeros(full.shape[:2],np.uint8)
for x1,y1,x2,y2 in [(125,350,267,468),(330,190,426,253),(798,280,922,373),(940,250,1021,354),(1055,235,1121,318),(750,451,1056,605),(1098,385,1201,549)]:
    region=(hsv[y1:y2,x1:x2,0]>15)&(hsv[y1:y2,x1:x2,0]<40)&(hsv[y1:y2,x1:x2,1]>65)&(hsv[y1:y2,x1:x2,2]>100)
    mask[y1:y2,x1:x2]=region.astype('uint8')*255
mask=cv2.dilate(mask,np.ones((3,3),np.uint8),iterations=1)
# Preserve partial edge alpha and clear all non-selected pixels.
full[:,:,3]=np.minimum(full[:,:,3],mask)
full[full[:,:,3]==0]=0
Image.fromarray(full).save(out/'GoldVault_Level_09_Coins.png',optimize=True)
print('coin overlay pixels:',int((mask>0).sum()))
