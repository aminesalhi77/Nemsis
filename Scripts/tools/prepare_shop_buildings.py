#!/usr/bin/env python3
"""Crop transparent padding from existing building art for shop previews."""
from pathlib import Path
from PIL import Image
from write_texture_import import write_import

art = Path('Assets/Buildings')
out = Path('Assets/UI/ShopKit')
for scene, source in {
    'GoldMine': 'gold mine.png', 'ManaWell': 'mana well.png',
    'Blacksmith': 'blacksmith.png', 'DefenseTower': 'defense tower.png',
    'MilitaryBarracks': 'military barrack.png', 'Aviary': 'aviary.png',
}.items():
    image = Image.open(art / source).convert('RGBA')
    bounds = image.getchannel('A').getbbox()
    if not bounds:
        raise ValueError(f'Empty building art: {source}')
    left, top, right, bottom = bounds
    pad = max(8, round(max(right-left, bottom-top) * .04))
    crop = image.crop((max(0, left-pad), max(0, top-pad), min(image.width, right+pad), min(image.height, bottom+pad)))
    crop.thumbnail((512, 512), Image.Resampling.LANCZOS)
    dest = out / f'Building_{scene}.png'
    crop.save(dest)
    write_import(str(dest))
    print(dest)
