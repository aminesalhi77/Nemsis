#!/usr/bin/env python3
"""Offline checks for grounded terrain, placement bounds and the starter shop."""
from pathlib import Path
import math
import hashlib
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
    assert image.size == (2730, 1536), image.size  # calibrated texture dimensions
    # The center of the previously approved clear grass remains pixel-exact.
    grass = image.convert('RGB').crop((1100, 500, 1600, 1000))
    assert hashlib.sha256(grass.tobytes()).hexdigest() == '05ca9bc6dc27652aa27856ee1915ebc9b8e397de3a584b6a72aa7e5163dfe103'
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
assert 'restore_saved_world(GameManager.saved_buildings_snapshot, [])' in world
assert 'func archives_legacy_obstacles() -> bool:' in world
assert 'GameManager.saved_obstacles_snapshot.duplicate(true)' in function(read('Scripts/Managers/BuildingManager.gd'), 'serialize_obstacles')
assert 'GROUND_SOURCE_SIZE := Vector2(2730.0, 1536.0)' in world
assert 'GROUND_FIELD_CENTER := Vector2(1364.0, 750.0)' in world
assert 'GROUND_FIELD_HALF := Vector2(1020.0, 610.0)' in world
assert 'get_map_world_bounds()' in function(world, '_update_camera_limits')
assert 'get_map_world_bounds()' in function(world, '_clamp_camera_position')
assert '_effective_min_zoom()' in function(world, '_setup_camera')
assert '_effective_min_zoom()' in function(world, '_unhandled_input')
# Model the camera and ground transforms for several resolutions and radii.
# These checks establish geometry, not whether the art itself looks right.
for radius in (1, 13, 20, 30):
    hx, hy = (radius + .5) * 64, (radius + .5) * 64 * 380 / 552
    scale = max(hx / 1020, hy / 610)
    width, height = 2730 * scale, 1536 * scale
    assert hx / scale <= 1020 + 1e-8 and hy / scale <= 610 + 1e-8
    assert math.isclose(width / height, 1365 / 768)
    for vw, vh in ((1920, 1080), (1280, 720), (390, 844), (844, 390)):
        zoom = max(.2, vw / width, vh / height)
        if zoom <= 3:
            assert vw / zoom <= width + 1e-8 and vh / zoom <= height + 1e-8
# Portal is one non-interactive sprite over the corresponding painted vortex.
portal = function(world, '_add_ground_portal')
assert 'ground_image.add_child(portal)' in portal and 'Vector2(1042.0, 105.5) * 2.0' in portal
shader = read('Scripts/Shaders/GroundedPortal.gdshader')
assert 'TIME' in shader and 'texture(TEXTURE' in shader
with Image.open(ROOT / 'Assets/Environment/Portal_Vortex.png') as image:
    assert image.size == (144, 190)
assert (ROOT / 'Assets/Environment/Portal_Vortex.png.import').is_file()
# The left platform uses a small crop of its own painted rune, not a new prop.
rune = function(world, '_add_ground_rune')
assert 'ground_image.add_child(rune)' in rune and 'Vector2(301.5, 147.5) * 2.0' in rune
rune_shader = read('Scripts/Shaders/GroundedRune.gdshader')
assert 'TIME' in rune_shader and 'texture(TEXTURE' in rune_shader
with Image.open(ROOT / 'Assets/Environment/Ground_Rune.png') as image:
    assert image.size == (110, 78)
assert (ROOT / 'Assets/Environment/Ground_Rune.png.import').is_file()
# Overlays must be extracted from this exact background, not an older map.
with Image.open(path) as background:
    for overlay, box in (('Portal_Vortex.png', (2012, 116, 2156, 306)), ('Ground_Rune.png', (548, 256, 658, 334))):
        with Image.open(ROOT / 'Assets/Environment' / overlay) as image:
            assert image.convert('RGB').tobytes() == background.crop(box).convert('RGB').tobytes()

hud = read('UIManager.gd')
setup = function(hud, '_setup_unified_top_hud')
assert '_hud_resource("Gold"' in setup and '_hud_resource("Gems"' in setup
assert '_hud_resource("Shards"' not in setup and '_shards_label' not in hud
assert '/ 2.0' in function(hud, '_apply_hud_anchors')
nav = function(hud, '_setup_world_bottom_nav')
assert all(x in nav for x in ('NavRosterButton', 'NavBattleButton', 'NavShopButton', 'NavClanButton'))
assert 'NavBaseButton' not in nav and '_setup_world_battle_button' not in hud
shop, data, manager = read('Scenes/shop_ui.gd'), read('Scripts/UI/ShopData.gd'), read('Scripts/Managers/BuildingManager.gd')
assert '"scene": "TownHall", "name": "Town Hall"' in data and '"TownHall": 0' in shop
begin = function(shop, '_begin_building_placement')
assert 'manager.start_placement(scene, 0)' in begin and 'spend_gold' not in begin
assert 'purchase_scene' in begin and 'purchase_cost' in begin
settle = function(manager, '_finalize_build_purchase')
assert 'consume_stored_building' in settle and 'spend_gold' in settle
assert '_finalize_build_purchase' in function(manager, '_try_place_building')
assert 'consume_stored_building' not in function(manager, 'cancel_placement')
for file in ('CombatScene.gd', 'TurnManager.gd'):
    original = subprocess.check_output(['git', 'show', f'origin/main:{file}'], cwd=ROOT, text=True)
    assert read(file) == original, file
print('PASS: calibrated ground, portal and rune overlays, archived blockers, radius/camera geometry, free Town Hall and four-tab dock')
