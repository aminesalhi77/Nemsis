#!/usr/bin/env python3
"""Prepare selected N coin and revised copies of shop assets with baked coins."""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parents[2]
raw=np.array(Image.open(root/'Concepts/Gold_N_Coin.png').convert('RGB'),dtype=np.int16)
r,g,b=(raw[:,:,i] for i in range(3))
# Edge-connected pink/magenta, including the original drop shadow. Coin
# yellows have green greater than blue; background has blue above green.
possible=(r>45)&(r-g>30)&(b-g>12)
_,labels=cv2.connectedComponents(possible.astype(np.uint8),connectivity=8)
seed=np.zeros(possible.shape,bool);seed[0,:]=possible[0,:];seed[-1,:]=possible[-1,:];seed[:,0]|=possible[:,0];seed[:,-1]|=possible[:,-1]
ids=np.unique(labels[seed]);ids=ids[ids!=0];bg=np.isin(labels,ids)
assert bg.mean()>.4
# Keep the largest connected object, dropping any isolated background specks.
fg=(~bg).astype(np.uint8);_,components,stats,_=cv2.connectedComponentsWithStats(fg,8)
idx=1+np.argmax(stats[1:,cv2.CC_STAT_AREA]);mask=(components==idx).astype(np.uint8)*255
# Supersampled resampling softens the otherwise hard binary edge.
rgba=np.dstack((raw.astype(np.uint8),mask));rgba[mask==0]=0
im=Image.fromarray(rgba,'RGBA');bbox=im.getchannel('A').getbbox();assert bbox
print('Coin source bounds:',bbox)
im=im.crop(bbox);im.thumbnail((248,248),Image.Resampling.LANCZOS)
icon=Image.new('RGBA',(256,256));icon.alpha_composite(im,((256-im.width)//2,(256-im.height)//2))
dest=root/'Assets/UI/Currency';dest.mkdir(parents=True,exist_ok=True)
icon.save(dest/'Gold_N_Coin.png',optimize=True)
# Existing shop chrome contains currency art baked into its left end. Copy it
# and overlay our coin in that same location, leaving original kit untouched.
placements=[('UI_Counter_Gold.png','Gold_N_Counter.png',(3,2,84,88)),
            ('UI_Button_Coin_Normal.png','Gold_N_Button_Normal.png',(35,23,79,68)),
            ('UI_Button_Coin_Pressed.png','Gold_N_Button_Pressed.png',(35,23,79,68))]
for source,target,(x0,y0,x1,y1) in placements:
 canvas=Image.open(root/'Assets/UI/ShopKit'/source).convert('RGBA')
 coin=icon.resize((x1-x0,y1-y0),Image.Resampling.LANCZOS)
 canvas.alpha_composite(coin,(x0,y0));canvas.save(dest/target,optimize=True)
 print(source,'->',target,canvas.size)
print('Matte, readability at HUD scale, and shop alignment require visual review.')
