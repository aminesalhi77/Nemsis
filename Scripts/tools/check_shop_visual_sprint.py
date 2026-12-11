#!/usr/bin/env python3
"""Offline guards for the visual-only shop pass; does not replace Godot testing."""
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[2]
shop = (root / 'Scenes/shop_ui.gd').read_text()
data = (root / 'Scripts/UI/ShopData.gd').read_text()
card = (root / 'Scenes/ShopCard.gd').read_text()
old_shop = subprocess.check_output(['git', 'show', 'origin/main:Scenes/shop_ui.gd'], cwd=root, text=True)
old_data = subprocess.check_output(['git', 'show', 'origin/main:Scripts/UI/ShopData.gd'], cwd=root, text=True)

def block(source, name):
    match = re.search(r'^func ' + name + r'\([^\n]*\).*?(?=^func |^# -|\Z)', source, re.M | re.S)
    assert match, name
    return match.group().strip()

for name in ('_buy_larva', '_buy_booster', '_request_build', '_spawn'):
    assert block(shop, name) == block(old_shop, name), f'economy path changed: {name}'
for name in ('LARVA_PRICES', 'LARVA_HATCH_HOURS'):
    pattern = r'const ' + name + r': Dictionary = \{[^}]*\}'
    assert re.search(pattern, data).group() == re.search(pattern, old_data).group(), name
for identity, visual in [('Cheester', 'Rare'), ('Crystalline Sovereign', 'Epic'), ('Wolfskin Warden', 'Legendary')]:
    assert re.search(r'"name": "' + identity + r'".*?"visual_rarity": "' + visual + '"', data, re.S), identity
for rarity in ('Common', 'Rare', 'Epic', 'Legendary'):
    path = root / 'Assets/UI/ShopKit' / f'UI_Card_Frame_{rarity}.png'
    assert path.is_file() and (path.with_suffix('.png.import')).is_file(), path
    assert path.name in card
assert 'CARD_GAP := 28.0' in shop
assert 'CARD_GAP * 3.0) / 4.0' in shop
for art in ('Art_Booster.png', 'Art_GemPouch.png', 'Art_Tome.png', 'Art_Decor.png', 'Art_Armory.png'):
    path = root / 'Assets/UI/ShopKit' / art
    assert art in shop and path.is_file() and path.with_suffix('.png.import').is_file(), art
assert 'viewport_root.move_child(_backdrop, 2)' in shop
assert 'fallback.color = Color("160c22")' in shop
assert '_make_larva_medallion(str(entry.get("larva", "")), 64.0)' in shop
assert 'medallion.offset_top = -84.0' in shop
assert 'var active: bool = str(sid) == section_id' in shop
assert 'stage_row.add_child(_left_arrow)' in shop and 'stage_row.add_child(_right_arrow)' in shop
assert '_select_gene(gene)' in shop and 'plate.visible = active' in shop
for visible_width in (1300.0, 1800.0, 1920.0):
    width = max(235.0, (visible_width - 3 * 28.0) / 4.0)
    assert abs(4 * width + 3 * 28.0 - visible_width) < 0.001
assert 'ShopCard.gd' in (root / 'Scenes/ShopCard.tscn').read_text()
print('PASS: visual rarity frames and sizing; purchase functions and hatch tables unchanged')
