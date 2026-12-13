#!/usr/bin/env python3
"""Offline source and alpha checks only; not Godot, visual or save testing."""
from pathlib import Path
from PIL import Image
root=Path(__file__).resolve().parents[2]
read=lambda p:(root/p).read_text()
scene=read('Scenes/Buildings/CityPath.tscn')
script=read('Scripts/World/CityPathBuilding.gd')
manager=read('Scripts/Managers/BuildingManager.gd')
world=read('Scripts/Managers/WorldMap.gd')
shop=read('Scenes/shop_ui.gd'); limits=read('Scripts/World/BuildingPurchaseLimits.gd')
panel=read('BuildingInfoPanel.gd'); ui=read('UIManager.gd')
assert 'grid_size = Vector2i(1, 1)' in scene and 'is_decoration = true' in scene
assert 'max_storage = 0' in script and 'building_data["income"] = 0' in script
assert 'tile.x / texture_size.x' in script and 'tile.y / texture_size.y' in script
assert 'CityPath' in shop and 'SECTION_DECOR' in shop and 'citypath' in limits
assert 'placed_buildings.has(check_pos)' in manager and '_occupy_footprint(target_grid, b_size, placed_ref)' in manager
remove=manager.split('func remove_city_path(',1)[1].split('\nfunc ',1)[0]
assert remove.index('SaveManager.save_game()') < remove.index('_clear_footprint')
assert 'building.set_ghost_mode(false)' in remove and '_continue_city_path_placement' in manager
assert 'Remove Path' in panel and 'remove_city_path' in panel
assert 'if type_key == "citypath":' in world and 'IslandGrassPaths' not in world
assert 'Close to another building' in ui
im=Image.open(root/'Assets/Decor/CityPath.png').convert('RGBA')
assert im.size==(256,128) and im.getchannel('A').getextrema()==(0,255)
assert all(im.getpixel(pt)[3]==0 for pt in [(0,0),(255,0),(0,127),(255,127)])
print('PASS: placeable path occupancy, shop, removal and alpha source checks (not Godot/save/visual tests).')
