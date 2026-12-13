#!/usr/bin/env python3
"""Key generated magenta UI concepts into bounded runtime textures.

No engine or UI rendering is performed. The original sources remain untouched.
The game must render text, icons, fill bars and interactive controls separately.
"""
from pathlib import Path
import shutil
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
src = root / 'Concepts/Breeding_UI_Assets'
out = root / 'Assets/UI/Breeder'
out.mkdir(parents=True, exist_ok=True)
shutil.copy2(src/'Background.png', out/'Background.png')
for name in ('Roster_Panel','Mutant_Card','Filter_Control','Breed_Button', 'Dna_Bar', 'Secondary_Button','Close_Button','Header_Plate'):
    arr = np.asarray(Image.open(src/(name+'_Magenta.png')).convert('RGB')).astype(np.float32)
    r,g,b = arr[:,:,0],arr[:,:,1],arr[:,:,2]
    # These assets contain no intentional magenta; only key strongly magenta
    # pixels. Fractional coverage retains anti-aliased borders.
    chroma = np.minimum(r-g,b-g)
    alpha = np.clip((110.0-chroma)/65.0,0,1)
    # Reduce pink contamination at keyed edges without recoloring opaque art.
    a = np.maximum(alpha, 0.001)
    for channel in (0,2):
        arr[:,:,channel] = np.where(alpha < .999, np.clip((arr[:,:,channel]-255*(1-alpha))/a,0,255), arr[:,:,channel])
    rgba = np.dstack([np.clip(arr,0,255).astype('uint8'), (alpha*255).astype('uint8')])
    rgba[rgba[:,:,3]==0,:3] = 0
    image = Image.fromarray(rgba,'RGBA')
    box = image.getchannel('A').getbbox()
    if box is None: raise ValueError(f'empty key: {name}')
    image = image.crop(box)
    image.thumbnail((1536,1024), Image.Resampling.LANCZOS)
    image.save(out/(name+'.png'), optimize=True)
    print(name, image.size)
