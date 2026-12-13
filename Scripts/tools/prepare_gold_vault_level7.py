#!/usr/bin/env python3
"""Matte original full art and generated empty-glass edit; inspect seams in game."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parents[2]
out=root/'Assets/Buildings/GoldVaultSpace';out.mkdir(parents=True,exist_ok=True)
for label, name in [('Full','GoldVault_Space_Level_07.png'),('Empty','GoldVault_Space_Level_07_Empty_Reference.png')]:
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
    Image.fromarray(rgba).save(out/f'GoldVault_Level_07_{label}.png',optimize=True)
    print(label,'magenta removed:',round(bg.mean()*100,1),'%')
