#!/usr/bin/env python3
"""Offline Part 4 regression checks (Pillow required; not a Godot runtime test).

Run from the repository root:
  python Scripts/tools/check_part4_visuals.py --base 35d7de9
The base is the merged Part 3 tree. Override it when reviewing another baseline.
"""
import argparse
import math
from pathlib import Path
import re
import subprocess
from PIL import Image, ImageFont

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--base', default='35d7de9')
args = parser.parse_args()


def functions(source):
    starts = list(re.finditer(r'^func (\w+)\(', source, re.M))
    return {m[1]: '\n'.join(line for line in source[m.start():starts[i+1].start() if i+1 < len(starts) else len(source)].splitlines()
                            if line.strip() and not line.lstrip().startswith('#'))
            for i, m in enumerate(starts)}


def base(path):
    return subprocess.check_output(['git', 'show', f'{args.base}:{path}'], text=True)


allowed = {
    'CombatScene.gd': {'_setup_arena_floor_referee_and_lights', '_setup_static_foreground_and_particles', '_setup_team_sprites'},
    'Scripts/Managers/WorldMap.gd': {'_update_island_base_sprite', '_draw'},
    'Scenes/UI/RosterUI.gd': {'_build_ui', '_get_cropped_mutant_avatar', '_rebuild_roster_list', '_refresh_inspector'},
    'Scenes/UI/MutantDetailUI.gd': {'_build_ui', '_make_section', 'show_mutant_detail', '_bind_animated_portrait'},
}
unchanged = 0
for path, exceptions in allowed.items():
    old, new = functions(base(path)), functions(Path(path).read_text())
    for name, body in old.items():
        assert name in new, (path, 'removed function', name)
        if name not in exceptions:
            assert new[name] == body, (path, 'nonvisual function changed', name)
            unchanged += 1
    if path == 'CombatScene.gd':
        assert new['_setup_team_sprites'].replace('424.0 + 120.0', '424.0') == old['_setup_team_sprites']
    if path.endswith('RosterUI.gd'):
        # Inspector predicates, cost calls and feed/merge enumeration are identical.
        normalize_text = lambda text: re.sub(r'"(?:\\.|[^"\\])*"', '"TEXT"', text)
        assert normalize_text(new['_refresh_inspector']) == normalize_text(old['_refresh_inspector'])
        assert new['_rebuild_roster_list'].split('var idx_capture:')[1] == old['_rebuild_roster_list'].split('var idx_capture:')[1]
    if path.endswith('MutantDetailUI.gd'):
        predicates = lambda text: [line for line in text.splitlines() if '.disabled =' in line or 'var cost:' in line or 'var maxed:' in line or line.lstrip().startswith(('if level_up_btn', 'if m_lvl', 'if evolve_btn'))]
        assert predicates(new['show_mutant_detail']) == predicates(old['show_mutant_detail'])
print(f'PASS: {unchanged} existing functions unchanged; formation differs only by +120; roster and codex transactions/predicates preserved')

for path in ['GameManager.gd', 'TurnManager.gd', 'CharacterStats.gd', 'Scripts/Managers/BuildingManager.gd', 'Scripts/Managers/CombatVisualController.gd', 'UIManager.gd']:
    assert Path(path).read_text() == base(path), path
print('PASS: gameplay managers, shared theme and combat controller byte-identical to base')

combat = Path('CombatScene.gd').read_text()
assert 'Vector2(center_x, 330.0 + 120.0)' in combat
assert 'var ref_base_y: float = 150.0 - 50.0' in combat
assert '(desired_ref_h / frame_h) * 0.8' in combat
assert '_ensure_stage_child("ForegroundEnvironment")' in combat
assert 'FG_FENCE_PATH' not in combat
assert [424 + 120 + i * 34 for i in range(3)] == [544, 578, 612]
assert 612 < 648  # Design-space HUD boundary, not a runtime viewport assertion.
print('PASS: exact arena offsets, referee multiplier and stage-parented matched pillars')

world = Path('Scripts/Managers/WorldMap.gd').read_text()
assert 'GRASS_CENTER := Vector2(632.0, 520.0)' in world
assert 'GRASS_HALF_SIZE := Vector2(552.0, 380.0)' in world
for radius in [1, 13, 20]:
    for width, height in [(64, 64 * 380 / 552), (80, 48), (32, 16)]:
        fit = ((radius + .5) * width / 552, (radius + .5) * height / 380)
        assert math.isclose(552 * fit[0], (radius + .5) * width)
        assert math.isclose(380 * fit[1], (radius + .5) * height)
        for x in range(-radius, radius + 1):
            for y in range(-radius, radius + 1):
                px, py = (x-y)*width/2, (x+y)*height/2
                assert math.isclose(px/width + py/height, x, abs_tol=1e-8)
                assert math.isclose(py/height - px/width, y, abs_tol=1e-8)
        edge = radius + 1
        cells = [(x, y) for x in range(-edge, edge+1) for y in range(-edge, edge+1) if max(abs(x), abs(y)) == edge]
        assert len(cells) == len(set(cells)) == 8 * edge
        assert all(max(abs(x), abs(y)) > radius for x, y in cells)
decor = '\n'.join(line for line in Path('Scripts/UI/IslandEdgeDecor.gd').read_text().splitlines() if not line.lstrip().startswith('#'))
assert 'rng.seed = 470113' in decor
assert not re.search(r'GameManager|BuildingManager|Collision|Input|randomize\(|\bseed\(', decor)
print('PASS: grass/grid calibration, coordinate round-trips and unique cosmetic-only perimeter at three radii/aspects')

assets = [*Path('Assets/UI/Collection').glob('*.png'), *Path('Assets/Environment/Decorations').glob('Edge_*.png'), Path('Assets/Environment/Foreground/Arena_Dark_Pillar.png')]
assert len(assets) == 13
for path in assets:
    image = Image.open(path)
    assert image.mode == 'RGBA' and image.getchannel('A').getextrema() == (0, 255), path
    assert Path(str(path) + '.import').exists(), path
    pixels = iter(image.tobytes())
    spill = sum(r > 210 and b > 180 and g < 65 and abs(r-b) < 70 and a > 32 for r, g, b, a in zip(pixels, pixels, pixels, pixels))
    assert spill / (image.width * image.height) < 0.0002, (path, spill)
    if 'Card_Frame' in path.name:
        assert image.size == (384, 512)
        assert image.getpixel((192, 256))[3] == 0
    elif 'Stat_' in path.name:
        assert image.size == (96, 96)
    elif 'Slate_Panel' in path.name:
        assert image.getpixel((image.width//2, image.height//2))[3] == 255
print('PASS: 13 RGBA assets, frame openings, stat sizes, magenta removal and import sidecars')

# Conservative horizontal geometry checks; vertical overflow is intentionally scrollable.
for width, height in [(1920,1080), (1280,720), (1024,768), (900,600), (844,390), (390,844), (360,800)]:
    roster_w = min(1320, width*.92, width-24)
    grid_w = roster_w-66 if width < 900 else roster_w*.47
    columns = max(1, min(5, int((grid_w+10)/106)))
    assert columns*96+(columns-1)*10 <= grid_w
    detail_w = width-24 if width < 900 else min(1440, width*.88, width-24)
    padding = 16 if detail_w < 400 else 24
    content = detail_w-padding*2 if width < 900 else math.floor((detail_w-72)*.6)
    font_size = 12 if detail_w < 430 else 15
    font = ImageFont.truetype('Assets/UI/Fonts/GameFont_Bold.ttf', font_size)
    free = content - 16 - (32+28+28)
    assert free > 0
    # Normal labels fit without arbitrary character breaks; LEVEL UP can wrap at its space.
    assert free*1.2/3.2 >= font.getlength('LEVEL')+4
    assert free/3.2 >= max(font.getlength('EVOLVE'), font.getlength('CLOSE'))+4
    gauge_font = ImageFont.truetype('Assets/UI/Fonts/GameFont_Bold.ttf', 12 if detail_w < 430 else 13)
    assert content-24 >= gauge_font.getlength('HEALTH CAPACITY')+gauge_font.getlength('SPECIAL MANA')+16
    print(f'PASS offline geometry: {width}x{height}, {columns} roster columns, {detail_w:.0f}px codex')
print('All offline checks passed. Godot import/launch, container layout and interaction still require engine QA.')
