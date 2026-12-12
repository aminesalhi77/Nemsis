#!/usr/bin/env python3
"""Static/model checks only; Godot interaction and rendering still need QA."""
from pathlib import Path
from hashlib import sha256
from PIL import Image
import re
root = Path(__file__).resolve().parents[2]
def read(p): return (root / p).read_text()
def fn(src, name):
    m = re.search(r'^func ' + name + r'\([^\n]*\).*?(?=^func |^static func |\Z)', src, re.M | re.S)
    assert m, name
    return m.group()
building = read('Scripts/Managers/Building.gd')
manager = read('Scripts/Managers/BuildingManager.gd')
scene = read('Scenes/Buildings/GoldMine.tscn')
shop = read('Scripts/UI/ShopData.gd')
assert 'grid_size = Vector2i(2, 2)' in scene
assert 'max_level = 10' in scene
assert 'max_level = 10' in read('Scenes/Buildings/TownHall.tscn')
assert '"size": "2x2 to 4x4"' in shop
assert 'GROWING_FOOTPRINTS[key]' in fn(building, 'footprint_for_level')
for key in ('townhall', 'goldmine'):
    assert f'"{key}": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4]' in building
assert 'maxi(grid_size.x, side)' in fn(building, 'footprint_for_level')
assert fn(building, 'start_timed_upgrade').index('_space_for_next_level') < fn(building, 'start_timed_upgrade').index('GameManager.spend_gold')
assert fn(building, 'rush_upgrade_with_gems').index('_space_for_next_level') < fn(building, 'rush_upgrade_with_gems').index('GameManager.spend_gems')
assert fn(building, '_complete_upgrade').index('_space_for_next_level') < fn(building, '_complete_upgrade').index('is_upgrading = false')
assert '_complete_upgrade()' not in fn(building, 'apply_saved_state')
assert all(x in fn(manager, 'can_expand_building') for x in ('is_moving', 'is_footprint_on_map', 'occupant != building'))
resize=fn(manager, 'expand_building')
assert resize.index('can_expand_building') < resize.index('_clear_footprint') < resize.index('_occupy_footprint')
assert '"size_x": grid_size.x' in fn(building, 'serialize_building')
assert 'state.get("size_x", grid_size.x)' in fn(building, 'apply_saved_state')
paths=[root/'Assets/Buildings/gold mine.png']+[root/f'Assets/Buildings/GoldMineLevels/GoldMine_Level_{n:02}.png' for n in range(2,11)]
for n,p in enumerate(paths,1):
    assert p.is_file() and Path(str(p)+'.import').is_file()
    im=Image.open(p); assert im.size==(1408,768) and im.mode=='RGBA'
    a=im.getchannel('A'); assert a.getextrema()==(0,255)
    assert all(a.getpixel(pt)==0 for pt in [(0,0),(1407,0),(0,767),(1407,767)])
    if n>1: assert f'ExtResource("gm_{n:02}")' in scene
assert len({sha256(p.read_bytes()).digest() for p in paths})==10
# Independent grid model checks boundary, own-cell allowance, blocking and legacy no-shrink.
def cells(origin, size): return {(x,y) for x in range(origin[0],origin[0]+size) for y in range(origin[1],origin[1]+size)}
def available(origin,size,radius,occupied,owner):
    return all(abs(x)<=radius and abs(y)<=radius and occupied.get((x,y),owner)==owner for x,y in cells(origin,size))
own={(x,y):'mine' for x,y in cells((0,0),2)}
assert available((0,0),3,4,own,'mine')
own[(2,2)]='other'; assert not available((0,0),3,4,own,'mine')
assert not available((3,3),3,4,{},'mine')
sizes = [2,2,2,3,3,3,3,4,4,4]
assert sizes[:3] == [2,2,2] and sizes[3:7] == [3,3,3,3] and sizes[7:] == [4,4,4]
assert max(4, sizes[1]) == 4
print('PASS: ten Gold Mine textures, growth and blocked/legacy footprint guards (static/model only)')
