#!/usr/bin/env python3
"""Small original VFX textures, deterministic and dependency-light (Pillow/numpy).
Transparent RGBA assets, no sprite sheets, downloads or baked animations.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
from write_texture_import import write_import

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT/'Assets/VFX/Attacks'


def save(name, alpha, rgb=(255,255,255)):
    a=np.clip(alpha*255,0,255).astype('uint8')
    rgba=np.zeros((*a.shape,4),dtype='uint8')
    rgba[:,:,:3]=rgb;rgba[:,:,3]=a
    path=OUT/(name+'.png');Image.fromarray(rgba).save(path,optimize=True)
    write_import(str(path.relative_to(ROOT)))


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    n=256
    y,x=np.mgrid[-1:1:complex(n),-1:1:complex(n)]
    r=np.sqrt(x*x+y*y)
    fade=np.clip(1-r*r,0,1)**3
    save('SoftGlow',np.exp(-r*r*5)*fade)
    save('Spark',np.exp(-x*x*7-y*y*180)*fade)
    rays=(np.exp(-x*x*650-y*y*5)+np.exp(-y*y*650-x*x*5))*.6
    rays+=(np.exp(-(x-y)**2*500-(x+y)**2*8)+np.exp(-(x+y)**2*500-(x-y)**2*8))*.18
    save('StarFlare',(rays+np.exp(-r*r*90)) * fade)
    rng=np.random.default_rng(28561)
    noise=np.zeros((n,n),dtype=float)
    for size,weight in [(4,.48),(8,.24),(16,.15),(32,.08),(64,.05)]:
        low=Image.fromarray((rng.random((size,size))*255).astype('uint8'))
        noise+=np.asarray(low.resize((n,n),Image.Resampling.BICUBIC),dtype=float)/255*weight
    # Soft lobes rather than a square/circle stamp; completely transparent border.
    lobes=.48+.52*noise
    density=np.clip((noise-.25)*2.3,0,1)*np.clip(1-(r/lobes)**2,0,1)**1.8
    density=np.asarray(Image.fromarray((density*255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.5)))/255
    save('SmokeWisp',density)
    print('Built four original 256px RGBA textures: glow, spark, flare, smoke; fixed seed28561.')


if __name__=='__main__':main()
