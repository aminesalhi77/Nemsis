"""Rebuild experimental Rift Bellower cutouts from the original concept.

Requires Pillow. This is a neutral-pose partition, not painted joint coverage;
visual inspection in motion is still required.
"""
from pathlib import Path
import json
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / 'Assets/Mutants/RiftBellower'
im = Image.open(ROOT / 'Source/RiftBellower_Concept.png').convert('RGBA')
w, h = im.size
# This source has a saturated magenta extraction backdrop. It has no intended
# magenta details. Remove enclosed backdrop too, not just border-connected areas.
pixels = im.load()
for y in range(h):
    for x in range(w):
        r, g, b, a = pixels[x, y]
        if r > 135 and b > 120 and g < 125 and r > g * 1.45 and b > g * 1.35:
            pixels[x, y] = (0, 0, 0, 0)
im.save(ROOT / 'RiftBellower_Keyed.png')
# These partitions exactly cover the rest image, but are only preliminary
# cutouts, not a substitute for separately painted occluded joint artwork.
polygons = {
    'arm_left': [(0,185),(350,185),(410,245),(430,340),(411,451),(420,768),(0,768)],
    'arm_right': [(970,275),(1050,300),(1100,340),(1408,340),(1408,768),(1030,768),(968,480)],
    'head': [(866,105),(937,98),(1000,120),(1028,175),(1024,246),(997,284),(937,300),(874,267),(838,219),(842,155)],
    'bell': [(392,150),(455,96),(567,48),(691,43),(783,72),(829,126),(831,198),(790,260),(737,308),(715,389),(681,443),(608,468),(539,450),(482,414),(421,344),(390,269)],
    'stone_top_left': [(443,20),(515,20),(515,101),(443,101)],
    'stone_top_mid': [(616,19),(663,19),(663,67),(616,67)],
    'stone_top_right': [(844,35),(897,35),(897,100),(844,100)],
    'stone_right': [(1044,210),(1090,210),(1090,254),(1044,254)],
}
remaining = Image.new('L', (w,h), 255)
bounds = {}
for name, polygon in polygons.items():
    mask = Image.new('L', (w,h)); ImageDraw.Draw(mask).polygon(polygon, fill=255)
    # Remove previously assigned areas if polygons overlap.
    from PIL import ImageChops
    mask = ImageChops.darker(mask, remaining)
    alpha = ImageChops.darker(im.getchannel('A'), mask)
    part = im.copy(); part.putalpha(alpha)
    box = alpha.getbbox()
    if box is None:
        raise ValueError(f'empty part: {name}')
    bounds[name] = list(box)
    part.crop(box).save(ROOT / 'Parts' / (name + '.png'))
    remaining = ImageChops.subtract(remaining, mask)
body = im.copy(); body.putalpha(ImageChops.darker(im.getchannel('A'), remaining))
box = body.getchannel('A').getbbox()
if box is None:
    raise ValueError('empty body')
bounds['body'] = list(box)
body.crop(box).save(ROOT / 'Parts/body.png')
(ROOT / 'Parts/part_bounds.json').write_text(json.dumps(bounds, indent=2) + '\n')
