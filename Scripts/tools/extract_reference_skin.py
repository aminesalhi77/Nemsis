#!/usr/bin/env python3
"""Extract text-free plates/rims/glyphs from the user-provided UI reference.
No sample numbers, foreign mutant portraits or painted labels enter the runtime.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from write_texture_import import write_import

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT/'references/ref_ui_direction_20261210.png'
OUT = ROOT/'Assets/UI/ReferenceSkin'


def keyed(image):
    pixels=np.array(image.convert('RGBA'),dtype=float)
    rgb=pixels[:,:,:3]
    magenta=np.minimum(rgb[:,:,0],rgb[:,:,2])-rgb[:,:,1]
    alpha=1-np.clip((magenta-30)/100,0,1)
    edge=(alpha>0)&(alpha<1)
    rgb[:,:,0][edge]=np.minimum(rgb[:,:,0][edge],rgb[:,:,1][edge]+20)
    rgb[:,:,2][edge]=np.minimum(rgb[:,:,2][edge],rgb[:,:,1][edge]+20)
    pixels[:,:,3]=alpha*255
    pixels[alpha==0,:3]=0
    return Image.fromarray(np.uint8(np.clip(pixels,0,255)))


def save(image,name):
    OUT.mkdir(exist_ok=True,parents=True)
    path=OUT/(name+'.png')
    image.save(path)
    write_import(str(path.relative_to(ROOT)))


def blank_plate(source,box,name,height):
    image=keyed(source.crop(box))
    image=image.crop(image.getbbox())
    pixels=np.array(image)
    h,w=pixels.shape[:2]
    # Preserve the entire beveled border. Replace the central label/icon field
    # with the underlying row's dark/gold texture tone, excluding pale lettering.
    for y in range(13,h-13):
        row=pixels[y,24:w-24,:3]
        order=np.argsort(row.mean(axis=1))
        tone=np.median(row[order[len(order)//8:len(order)//2]],axis=0)
        pixels[y,18:w-18,:3]=tone
        pixels[y,18:w-18,3]=255
    image=Image.fromarray(pixels).resize((round(w*height/h),height),Image.Resampling.LANCZOS)
    rim=Image.new('RGBA',(image.width+2,image.height+2))
    rim.alpha_composite(image,(1,1))
    save(rim,name)


def main():
    source=Image.open(SOURCE)
    blank_plate(source,(59,89,323,177),'Button_Gold',72)
    blank_plate(source,(630,89,893,177),'Button_Blue',72)
    blank_plate(source,(1053,84,1174,133),'Button_Bronze',56)
    blank_plate(source,(919,139,1041,189),'Button_Red',56)
    # Keep only the clean outer ornate frame. Replace every painted portrait,
    # sample label and meter inside with a quiet dark field for native content.
    for name, box, fill in [
        ('Panel_Bronze', (61,398,406,544), (39,29,20)),
        ('Panel_Navy', (438,398,783,544), (17,27,41)),
    ]:
        panel = keyed(source.crop(box))
        painter = ImageDraw.Draw(panel)
        for y in range(12, panel.height-12):
            t = (y-12)/max(1,panel.height-24)
            tone = tuple(int(c*(1.12-0.22*t)) for c in fill)+(255,)
            painter.line((12,y,panel.width-13,y), fill=tone)
        save(panel, name)
    banner = keyed(source.crop((56,236,626,306)))
    rgba = np.array(banner)
    for y in range(18, 52):
        rgba[y,100:484,:3] = np.median(rgba[y,83:97,:3],axis=0)
        rgba[y,100:484,3] = 255
    save(Image.fromarray(rgba), 'League_Banner')
    boxes={
        'All':(57,573,135,650),'Pyro':(140,576,207,644),
        'Aqua':(218,576,286,644),'Terra':(296,576,364,644),
        'Aether':(374,576,442,644),'Umbra':(451,576,520,644),
        'Mecha':(528,576,597,644),'Prism':(606,576,675,644)
    }
    for name,box in boxes.items():
        image=keyed(source.crop(box)).resize((80,80),Image.Resampling.LANCZOS)
        rgba=np.array(image)
        y,x=np.mgrid[0:80,0:80]
        radius=np.hypot(x-39.5,y-39.5)
        # Keep only outer metal/chamfer rim, remove painted text and icon from
        # its center. Godot draws the inner disc and ALL labels dynamically.
        rgba[:,:,3]=np.minimum(rgba[:,:,3],np.uint8(np.clip((radius-27)/2,0,1)*255))
        rgba[rgba[:,:,3]==0,:3]=0
        save(Image.fromarray(rgba),'Gene_Rim_'+name)
        if name=='All': continue
        # Source glyphs are above the painted names; no baked spelling survives.
        cx=(box[0]+box[2])//2
        glyph=keyed(source.crop((cx-19,box[1]+7,cx+19,box[1]+35)))
        rgba=np.array(glyph,dtype=float)
        # Bright symbol paint over a dark disc; soft alpha excludes the disc.
        brightness=rgba[:,:,:3].max(axis=2)
        rgba[:,:,3]*=np.clip((brightness-108)/45,0,1)
        rgba[rgba[:,:,3]==0,:3]=0
        save(Image.fromarray(np.uint8(rgba)).resize((54,40),Image.Resampling.LANCZOS),'Gene_Glyph_'+name)
    print('Extracted 4 blank buttons + 2 blank ornate panels + blank league banner + 8 rims/7 glyphs; labels remain native')


if __name__=='__main__': main()
