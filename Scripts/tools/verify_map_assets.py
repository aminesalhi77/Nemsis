#!/usr/bin/env python3
"""Offline checks for grounded terrain, placement bounds and the starter shop."""
from pathlib import Path
import math
import re
import subprocess
from PIL import Image
ROOT = Path(__file__).resolve().parents[2]

def read(path):
    return (ROOT / path).read_text(encoding='utf-8')

def function(source, name):
    match = re.search(r'^func ' + re.escape(name) + r'\([^\n]*\).*?(?=^func |\Z)', source, re.M | re.S)
    assert match, name
    return match.group(0)

path = ROOT / 'Assets/Environment/GroundedMap_BG.png'
with Image.open(path) as image:
    image.verify()
with Image.open(path) as image:
    assert image.size == (1365, 768), image.size  # calibrated source size
assert Path(str(path) + '.import').is_file()
world, scene = read('Scripts/Managers/WorldMap.gd'), read('Scenes/worldmap.tscn')
assert '@export var map_radius: int = 20:' in world and 'map_radius = 20' in scene
assert 'ground_texture = ExtResource' in scene and 'GroundedMap_BG.png' in scene
for forbidden in ('_spawn_initial_obstacles', '_spawn_natural_border', 'TreeWind', 'CosmeticIslandEdge',
                  'NewLushIsland', 'LivingPerimeter', '_rebuild_living_perimeter',
                  '_add_perimeter_prop', '_add_waterfall_flow', 'GPUParticles2D', 'FloatingRock'):
    assert forbidden not in world, forbidden
assert 'WorldBackground' not in scene and 'GPUParticles2D' not in scene
assert not (ROOT / 'Scripts/UI/TreeWind.gd').exists()
assert not (ROOT / 'Scripts/UI/FloatingRock.gd').exists()
assert 'restore_saved_world(GameManager.saved_buildings_snapshot, GameManager.saved_obstacles_snapshot)' in world
assert 'GROUND_SOURCE_SIZE := Vector2(1365.0, 768.0)' in world
assert 'GROUND_FIELD_CENTER := Vector2(682.0, 365.0)' in world
assert 'GROUND_FIELD_HALF := Vector2(460.0, 250.0)' in world
assert 'get_map_world_bounds()' in function(world, '_update_camera_limits')
assert 'get_map_world_bounds()' in function(world, '_clamp_camera_position')
assert '_effective_min_zoom()' in function(world, '_setup_camera')
assert '_effective_min_zoom()' in function(world, '_unhandled_input')
# Model the camera and ground transforms for several resolutions and radii.
# These checks establish geometry, not whether the art itself looks right.
for radius in (1, 13, 20, 30):
    hx, hy = (radius + .5) * 64, (radius + .5) * 64 * 380 / 552
    scale = max(hx / 460, hy / 250)
    width, height = 1365 * scale, 768 * scale
    assert hx / scale <= 460 + 1e-8 and hy / scale <= 250 + 1e-8
    assert math.isclose(width / height, 1365 / 768)
    for vw, vh in ((1920, 1080), (1280, 720), (390, 844), (844, 390)):
        zoom = max(.2, vw / width, vh / height)
        if zoom <= 3:
            assert vw / zoom <= width + 1e-8 and vh / zoom <= height + 1e-8
hud = read('UIManager.gd')
nav = function(hud, '_setup_world_bottom_nav')
assert all(x in nav for x in ('NavRosterButton', 'NavBattleButton', 'NavShopButton', 'NavClanButton'))
assert 'NavBaseButton' not in nav and '_setup_world_battle_button' not in hud
shop, data, manager = read('Scenes/shop_ui.gd'), read('Scripts/UI/ShopData.gd'), read('Scripts/Managers/BuildingManager.gd')
assert '"scene": "TownHall", "name": "Town Hall"' in data and '"TownHall": 0' in shop
begin = function(shop, '_begin_free_town_hall')
assert 'manager.start_placement(scene, 0)' in begin and 'spend_gold' not in begin
assert 'consume_stored_town_hall' in function(manager, '_try_place_building')
assert 'consume_stored_town_hall' not in function(manager, 'cancel_placement')
assert 'GameManager.add_inventory_item(item_id, 1)' in function(shop, '_buy_building')
for file in ('CombatScene.gd', 'TurnManager.gd', 'GameManager.gd', 'Scripts/Managers/BuildingManager.gd', 'Scenes/shop_ui.gd'):
    original = subprocess.check_output(['git', 'show', f'origin/main:{file}'], cwd=ROOT, text=True)
    assert read(file) == original, file
print('PASS: calibrated ground, radius/camera geometry, no spawned perimeter, free Town Hall and four-tab dock')
