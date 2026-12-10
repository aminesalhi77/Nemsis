#!/usr/bin/env python3
"""Key/crop original generated UI plates, derive blue chrome, write import sidecars.
Sources are retained under Assets/UI/Squad/Source (not imported by Godot).
"""
from pathlib import Path
import shutil
import numpy as np
from PIL import Image
from write_texture_import import write_import

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT/'Assets/UI/Squad'


def main():
    source = BASE/'Source'
    source.mkdir(exist_ok=True)
    (source/'.gdignore').write_text('')
    for name in ['Squad_Panel', 'Squad_Start_Button']:
        path = BASE/f'{name}.png'
        raw = source/path.name
        if not raw.exists(): shutil.copyfile(path, raw)
        image = Image.open(raw).convert('RGBA')
        pixels = np.asarray(image, dtype=float)
        rgb = pixels[:,:,:3]
        excess = np.minimum(rgb[:,:,0], rgb[:,:,2])-rgb[:,:,1]
        alpha = 1-np.clip((excess-35)/95,0,1)
        # Remove magenta contamination at the antialiased keyed edge, not from
        # the opaque gold/navy panel. RGB under alpha=0 is cleared too.
        edge = (alpha > 0) & (alpha < 1)
        rgb[:,:,0][edge] = np.minimum(rgb[:,:,0][edge], rgb[:,:,1][edge]+25)
        rgb[:,:,2][edge] = np.minimum(rgb[:,:,2][edge], rgb[:,:,1][edge]+25)
        pixels[:,:,3] = alpha*255
        pixels[alpha == 0,:3] = 0
        image = Image.fromarray(np.uint8(np.clip(pixels,0,255)))
        image = image.crop(image.getbbox())
        height = 192 if name == 'Squad_Panel' else 64
        image = image.resize((round(image.width*height/image.height),height), Image.Resampling.LANCZOS)
        # Transparent one-pixel safety rim prevents bilinear edge sampling seams.
        padded = Image.new('RGBA',(image.width+2,image.height+2))
        padded.alpha_composite(image,(1,1))
        padded.save(path)
        write_import(str(path.relative_to(ROOT)))
    image = Image.open(BASE/'Squad_Start_Button.png').convert('RGBA')
    pixels = np.array(image,dtype=float)/255
    gray = pixels[:,:,:3].mean(axis=2)
    pixels[:,:,0] = 0.025+gray*0.16
    pixels[:,:,1] = 0.07+gray*0.31
    pixels[:,:,2] = 0.12+gray*0.39
    pixels[pixels[:,:,3] == 0,:3] = 0
    path = BASE/'Squad_Button_Blue.png'
    Image.fromarray(np.uint8(np.clip(pixels*255,0,255))).save(path)
    write_import(str(path.relative_to(ROOT)))
    write_import(str((BASE/'Squad_Backdrop.png').relative_to(ROOT)))
    print('Prepared original squad panel/gold/blue nine-slice plates; source art retained, keyed edges cleaned')


if __name__ == '__main__': main()
