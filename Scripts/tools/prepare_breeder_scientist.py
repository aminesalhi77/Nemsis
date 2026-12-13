#!/usr/bin/env python3
"""Key the local scientist concept; inspect alpha edges visually."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
a = np.asarray(Image.open(root/'Concepts/Breeder_Scientist_Facing_Magenta.png').convert('RGB'))
r,g,b = (a[:,:,i].astype('int16') for i in range(3))
bg = (r>100)&(b>85)&(g<135)&(r-g>65)&(b-g>50)
assert bg.mean() > .5
alpha = np.where(bg,0,255).astype('uint8')
near = cv2.dilate(bg.astype('uint8'),np.ones((3,3),np.uint8),iterations=2).astype(bool)&~bg
spill = np.maximum(0,np.minimum(r,b)-g)
alpha[near] = np.minimum(alpha[near],np.clip((145-spill[near])*255/75,0,255).astype('uint8'))
rgba = np.dstack((a,alpha)); rgba[alpha==0] = 0
im=Image.fromarray(rgba,'RGBA'); bounds=im.getbbox(); assert bounds and bounds[1]>0 and bounds[3]<im.height
im=im.crop(bounds)
out=root/'Assets/Buildings/Breeder/Breeder_Scientist.png';im.save(out,optimize=True)
print('Scientist:', im.size, 'background removed:', round(bg.mean()*100,1),'%')
