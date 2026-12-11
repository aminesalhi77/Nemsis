#!/usr/bin/env python3
"""Static checks for the grounded living map; does not run Godot."""
from pathlib import Path
import re
import subprocess
from PIL import Image
ROOT = Path(__file__).resolve().parents[2]

def read(path):
    return (ROOT / path).read_text(encoding='utf-8')

def function(source, name):
    m = re.search(r'^func ' + re.escape(name) + r'\([^\n]*\).*?(?=^func |\Z)', source, re.M | re.S)
    assert m, name
    return m.group(0)

assets = ['Assets/Environment/GroundedMap_BG.png', 'Assets/Environment/Particles/Water_Droplet.png']
assets += [f'Assets/Environment/Decorations/Living/Env_{x}.png' for x in ('Portal_Arch', 'Floating_Rock', 'Crystal_Cluster', 'Waterfall_Static')]
for name in assets:
    path = ROOT / name
    with Image.open(path) as image:
        image.verify()
    with Image.open(path) as image:
        assert image.width > 0 and image.height > 0, name
        if 'Living/' in name or '/Particles/' in name:
            assert image.mode == 'RGBA' and image.getchannel('A').getextrema() == (0, 255), name
    assert Path(str(path) + '.import').is_file(), name
world, scene = read('Scripts/Managers/WorldMap.gd'), read('Scenes/worldmap.tscn')
assert '@export var map_radius: int = 20:' in world and 'map_radius = 20' in scene
assert 'ground_texture = ExtResource' in scene and 'GroundedMap_BG.png' in scene
assert all(x not in world for x in ['_spawn_initial_obstacles', '_spawn_natural_border', 'TreeWind', 'CosmeticIslandEdge', 'NewLushIsland'])
assert 'restore_saved_world(GameManager.saved_buildings_snapshot, GameManager.saved_obstacles_snapshot)' in world
assert 'var outer_radius: int = map_radius + 2' in function(world, 'get_map_world_bounds')
assert 'get_map_world_bounds()' in function(world, '_update_camera_limits')
assert 'get_map_world_bounds()' in function(world, '_clamp_camera_position')
for name in ('_rebuild_living_perimeter', '_add_perimeter_prop', '_add_portal_vortex', '_add_waterfall_flow'):
    body = '\n'.join(x for x in function(world, name).splitlines() if not x.lstrip().startswith('#'))
    assert not re.search(r'BuildingManager|register_obstacle|CollisionShape|Area2D|SaveManager', body), name
assert 'var e: int = map_radius + 2' in world
assert 'Vector3(0, 980, 0)' in world and 'particles.amount = 35' in world and 'particles.emitting = true' in world
assert 'noise_tex' in world and 'TIME' in read('Scripts/Shaders/PortalShader.gdshader')
assert 'origin - 15.0, 3.0' in read('Scripts/UI/FloatingRock.gd')
assert not (ROOT / 'Scripts/UI/TreeWind.gd').exists()
hud = read('UIManager.gd')
nav = function(hud, '_setup_world_bottom_nav')
assert all(x in nav for x in ('NavRosterButton', 'NavBattleButton', 'NavShopButton', 'NavClanButton'))
assert 'NavBaseButton' not in nav and '_setup_world_battle_button' not in hud
assert ' / 4.0' in function(hud, '_apply_hud_anchors')
shop, data, manager = read('Scenes/shop_ui.gd'), read('Scripts/UI/ShopData.gd'), read('Scripts/Managers/BuildingManager.gd')
assert '"scene": "TownHall", "name": "Town Hall"' in data and '"TownHall": 0' in shop
begin = function(shop, '_begin_free_town_hall')
assert 'manager.start_placement(scene, 0)' in begin and 'spend_gold' not in begin
assert 'consume_stored_town_hall' in function(manager, '_try_place_building')
assert 'consume_stored_town_hall' not in function(manager, 'cancel_placement')
assert 'GameManager.add_inventory_item(item_id, 1)' in function(shop, '_buy_building')
for path in ('CombatScene.gd', 'TurnManager.gd'):
    baseline = subprocess.check_output(['git', 'show', f'origin/main:{path}'], cwd=ROOT, text=True)
    assert read(path) == baseline, path
for w in (320, 390, 800, 1280):
    nav_width = min(1060, w - 24)
    tab_width = (nav_width - 52 - (18 if w < 640 else 30)) / 4
    assert tab_width >= 44, (w, tab_width)
print('PASS: grounded map assets, radius/camera, non-colliding perimeter, free starter placement, four-tab HUD and combat file checks')
