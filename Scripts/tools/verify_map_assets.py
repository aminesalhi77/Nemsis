#!/usr/bin/env python3
"""Static checks for the cosmetic world-map update. No Godot execution."""
from pathlib import Path
import re
import subprocess
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]

def read(path):
    return (ROOT / path).read_text(encoding='utf-8')

def previous(path):
    return subprocess.check_output(['git', 'show', f'origin/main:{path}'], cwd=ROOT, text=True)

def functions(source):
    return {m.group(1): m.group(0) for m in re.finditer(r'^func (\w+)\([^\n]*\).*?(?=^func |\Z)', source, re.M | re.S)}

assets = [f'Assets/Environment/Decorations/Env_{name}.png' for name in ('Waterfall_Base', 'Crystal_Cluster', 'Stone_Steps', 'Dirt_Path')]
assets += ['Assets/Environment/Particles/Star_Particle.png', 'Assets/Environment/Particles/Water_Droplet.png', 'Assets/Environment/Space_Nebula.png', 'Assets/Environment/NewLushIsland.png', 'Assets/UI/WorldMap/UI_BattleButton_Gold.png', 'Assets/UI/Theme/UI_Menu_Dock_BG.png']
for asset in assets:
    path = ROOT / asset
    with Image.open(path) as img:
        img.verify()
    with Image.open(path) as img:
        assert img.width > 0 and img.height > 0, asset
        if '/Decorations/Env_' in asset or '/WorldMap/' in asset or asset.endswith('NewLushIsland.png') or '/Particles/' in asset:
            assert img.mode == 'RGBA' and img.getchannel('A').getextrema() == (0, 255), asset
    assert Path(str(path) + '.import').is_file(), asset

for path in ('GameManager.gd', 'Scripts/Managers/BuildingManager.gd', 'CombatScene.gd', 'TurnManager.gd'):
    assert read(path) == previous(path), f'Gameplay changed: {path}'
world = read('Scripts/Managers/WorldMap.gd')
old_world = previous('Scripts/Managers/WorldMap.gd')
current_functions, old_functions = functions(world), functions(old_world)
for name, body in old_functions.items():
    if name not in ('_update_cosmetic_border', '_draw', '_update_cliff_accents', '_add_cliff_sprite', '_setup_environment_materials_and_nodes'):
        assert current_functions.get(name) == body, f'Nonvisual world function changed: {name}'
assert 'decor.rebuild(map_radius' in world and '_update_cliff_accents()' in current_functions['_update_cosmetic_border']
for name in ('_update_cliff_accents', '_add_cliff_sprite', '_add_waterfall_particles'):
    body = current_functions[name]
    for forbidden in ('BuildingManager', 'register_obstacle', 'placed_buildings', 'SaveManager', 'CollisionShape', 'Area2D'):
        # A comment explicitly states the lack of BuildingManager use.
        assert forbidden not in '\n'.join(line for line in body.splitlines() if not line.lstrip().startswith('#')), (name, forbidden)
edge = read('Scripts/UI/IslandEdgeDecor.gd')
assert 'mini(cells.size(), 100)' in edge and 'while i < count:' in edge and 'i += 1' in edge
assert 'var edge: int = radius + 1' in edge
for radius in (1, 13, 30, 100):
    edge_coord = radius + 1
    n_cells = 8 * edge_coord
    count = min(n_cells, 100)
    samples = [int(i * n_cells / count) for i in range(count)]
    assert len(set(samples)) == count <= 100
background = read('Scripts/Managers/WorldBackground.gd')
wind = read('Scripts/UI/TreeWind.gd')
shader = read('Assets/Environment/Shaders/NebulaDrift.gdshader')
assert 'Vector3(0, 10, 0)' in background and '_stars.amount = 100' in background
assert '_resize_stars' in background and '_star_material.color_ramp = ramp' in background
assert 'stream.amount = 38' in world and 'splash.amount = 12' in world
assert world.count('Vector3(0, 980, 0)') == 2
assert 'prop.set_script(TREE_WIND)' in edge and 'rotation_degrees' in wind and 'set_loops()' in wind
assert 'TIME * drift_speed' in shader
hud = read('UIManager.gd')
assert all(x in hud for x in ('NavBaseButton', 'NavRosterButton', 'NavBattleButton', 'NavShopButton', 'NavClanButton'))
assert 'Clans coming soon!' in hud and 'clan.disabled = true' not in hud
assert '_shards_label.text = "0"' in hud and 'xp.value = 50.0' in hud
assert 'res://Assets/Environment/NewLushIsland.png' in world and 'show_subtle_grid_lines: bool = false' in world
assert 'var waterfalls: Array[Vector2i]' in world and 'Env_Stone_Steps.png' in world
assert '_battle_button.pressed.connect(_on_fight_pressed)' in hud
assert 'main_node.go_to_combat()' in hud
assert 'selected.offset_top = -15' in hud and 'create_menu_dock_stylebox()' in hud
assert '(nav_width - 52 - (24 if ultra_narrow else 40)) / 5.0' in hud
# Basic reserved-area geometry; it cannot replace a visual device test.
for w, h in [(1920, 1080), (1280, 720), (800, 450), (390, 844), (320, 568)]:
    narrow, short = w < 640, h < 500
    nav_h = 90 if narrow else (72 if short else 80)
    battle_h = 50 if short else 68
    nav_top = h - nav_h - 12
    battle_bottom = h - nav_h - 18
    battle_top = battle_bottom - battle_h
    assert battle_bottom <= nav_top - 6 and battle_top >= 0, (w, h)
    tab_width = (min(1060, w - 24) - 52 - (24 if narrow else 40)) / 5
    assert tab_width >= 44, (w, h, tab_width)
print('PASS: assets, bounded cosmetic-only decorations, protected gameplay files, HUD routing and baseline layout math')
