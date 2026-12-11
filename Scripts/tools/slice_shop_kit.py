#!/usr/bin/env python3
"""Extract the supplied shop reference sheets into individual PNGs.

Requires Pillow, NumPy and SciPy. Run from the repository root. Keying is
restricted to magenta connected to the crop boundary, preserving purple art
inside the assets. Review output at native size before using it in the UI.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from write_texture_import import write_import

SOURCE = Path('Assets/ShopReferenceSheets')
OUTPUT = Path('Assets/UI/ShopKit')
# Rectangles are inclusive of small outer margins; x, y, width, height.
SHEETS = {
    6: [
        ('Dock_Active', (127, 68, 351, 167)), ('Dock_Inactive', (507, 106, 330, 112)), ('Dock_Hover', (873, 104, 336, 118)),
        *[(f'Category_{n}', (x, 252, 174, 178)) for n,x in zip(('Buildings','Mutants','Decor','Armory','Boosters'), (191,388,584,781,978))],
        *[(f'Gene_{n}', (x, 449, 140, 140)) for n,x in zip(('Mechatron','Prismatic','Beastkin','Voidspawn','Biomech','Elemental'), (215,370,525,680,835,990))],
        ('Corner_Left', (21,537,200,199)), ('Corner_Right', (1122,537,201,199)), ('Wing_Divider', (550,599,244,135)),
    ],
    7: [
        ('Filter_Bar', (68,66,1208,147)), ('Filter_Active', (63,224,397,116)), ('Filter_Inactive', (483,239,378,96)), ('Filter_Hover', (884,233,398,108)),
        *[(f'Button_{n}', (x,y,w,h)) for n,x,y,w,h in [
            ('Coin_Normal',68,372,285,94),('Green_Normal',377,372,295,94),('Small_Dark_Normal',695,372,171,94),('Plain_Dark_Normal',895,373,176,93),('Stone_Normal',1100,372,175,94),
            ('Coin_Pressed',68,479,285,94),('Green_Pressed',377,479,295,94),('Small_Dark_Pressed',696,479,170,94),('Gold',895,479,176,94),('Stone_Pressed',1100,479,175,94)]],
        *[(f'Banner_{n}', (x,613,188,66)) for n,x in zip(('Common','Epic','Rare','Legendary'), (69,274,479,684))],
        *[(f'Badge_{i+1}', (x,602,86,86)) for i,x in enumerate((900,997,1097,1192))],
    ],
    8: [('Card_Frame_Common',(32,108,300,542)), ('Card_Frame_Epic',(359,108,299,542)), ('Card_Frame_Rare',(686,108,299,542)), ('Card_Frame_Legendary',(1009,108,307,542))],
    9: [('TopBar',(177,28,990,250)), ('Chrome_Corner_Left',(66,278,204,204)), ('Chrome_Divider_Left',(293,275,348,93)), ('Chrome_Divider_Right',(704,279,347,87)), ('Chrome_Corner_Right',(1074,278,204,204)), ('Counter_Gold',(321,390,272,91)), ('Counter_Gem',(624,392,275,86)), ('Close',(941,393,83,83)), ('Dock',(48,501,1248,229))],
}

def key_background(image: Image.Image) -> Image.Image:
    rgb = np.asarray(image.convert('RGB')).astype(np.int16)
    r, g, b = (rgb[:,:,i] for i in range(3))
    # A boundary-connected matte protects purple/magenta details enclosed by art.
    candidate = (r > 170) & (b > 170) & (g < 100) & (r - g > 110) & (b - g > 110)
    seeds = np.zeros(candidate.shape, dtype=bool)
    seeds[0,:] = candidate[0,:]; seeds[-1,:] = candidate[-1,:]
    seeds[:,0] |= candidate[:,0]; seeds[:,-1] |= candidate[:,-1]
    matte = ndimage.binary_propagation(seeds, mask=candidate)
    rgba = np.dstack((rgb.astype(np.uint8), np.where(matte, 0, 255).astype(np.uint8)))
    rgba[matte, :3] = 0
    return Image.fromarray(rgba, 'RGBA')

def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for number, assets in SHEETS.items():
        with Image.open(SOURCE / f'image-{number}.png') as sheet:
            for name, (x,y,w,h) in assets:
                output = OUTPUT / f'UI_{name}.png'
                key_background(sheet.crop((x,y,x+w,y+h))).save(output)
                write_import(str(output))
                print(output)

if __name__ == '__main__':
    main()
