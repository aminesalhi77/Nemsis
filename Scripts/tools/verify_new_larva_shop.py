#!/usr/bin/env python3
"""Offline catalog, assets, shop routing and visual identity checks (not Godot)."""
import json, re
from pathlib import Path
import numpy as np
from PIL import Image
root = Path(__file__).resolve().parents[2]
rows = [
    ('Pyro', 'Pyro', 'Common', ['Pyro']), ('Aqua', 'Aqua', 'Common', ['Aqua']),
    ('Terra', 'Terra', 'Common', ['Terra']), ('Aether', 'Aether', 'Common', ['Aether']),
    ('Umbra', 'Umbra', 'Common', ['Umbra']), ('Mecha', 'Mecha', 'Common', ['Mecha']),
    ('Prism', 'Prism', 'Common', ['Prism']),
    ('AbyssalDiver', 'Abyssal Diver', 'Epic', ['Aqua', 'Mecha', 'Umbra']),
    ('SkeletonKing', 'Skeleton King', 'Epic', ['Umbra', 'Terra', 'Mecha']),
    ('Gravebound', 'Gravebound', 'Rare', ['Umbra', 'Terra']),
    ('DreadCavalier', 'Dread Cavalier', 'Legendary', ['Umbra', 'Terra', 'Aether', 'Pyro']),
    ('EmberSerpent', 'Ember Serpent', 'Legendary', ['Pyro', 'Umbra', 'Aether', 'Terra']),
    ('CrowReactor', 'Crow Reactor', 'Epic', ['Mecha', 'Umbra', 'Pyro']),
]
shop = (root/'Scripts/UI/ShopData.gd').read_text()
ui = (root/'Scenes/shop_ui.gd').read_text()
visuals = (root/'Scripts/Mutants/MutantVisuals.gd').read_text()
rig_script = (root/'Scripts/Mutants/MutantRig.gd').read_text()
manager = (root/'GameManager.gd').read_text()
catalogs = []
for path in ('Data/mutants.json', 'Data/game_data.json'):
    data = json.loads((root/path).read_text())
    ids = [e['id'] for e in data['mutants']]
    assert len(ids) == len(set(ids))
    catalogs.append({e['id']:e for e in data['mutants']})
for i, (key, name, rarity, genes) in zip([101,102,103,104,105,106,107,109,110,108,111,112,113], rows):
    identity = f'mutant_{i:03}'
    entry = catalogs[0][identity]
    assert entry == catalogs[1][identity] and entry['shop_larva_only'] is True
    assert (entry['name'], entry['rarity'], entry['genes'], entry['sheet_prefix']) == (name, rarity, genes, key)
    assert len(genes) == {'Common':1, 'Rare':2, 'Epic':3, 'Legendary':4}[rarity]
    assert [m['gene'] for m in entry['gene_attacks']] == genes
    settings = json.loads((root/f'Assets/Mutants/{key}/{key}_Motion.json').read_text())
    motion = dict(settings.get('animations', {}))
    for clip, path in settings.get('animation_files', {}).items():
        assert clip not in motion and path.startswith('res://')
        assert f'"{path}": preload("{path}")' in rig_script
        data = json.loads((root/path.removeprefix('res://')).read_text())
        assert isinstance(data, dict) and 'poses' in data
        motion[clip] = data
    assert 'idle' in motion and 'flex' in motion
    for move in entry['gene_attacks']:
        assert move['animation'] in motion and move['status'] == 'animated'
    card = re.search(r'\{\s*"id": "'+identity+r'".*?\}', shop, re.S).group(0)
    assert f'"name": "{name}"' in card and f'"rarity": "{rarity}"' in card
    assert f'"visual_rarity": "{rarity}"' in card and f'"larva": "Larva_{key}.png"' in card
    assert f'"{key}": {{"id": "{identity}"' in visuals
    assert f'"{name}": {{' in ui and f'Assets/Mutants/{key}/{key}_Rig.json' in ui
    im = Image.open(root/f'Assets/UI/Theme/Larva_{key}.png').convert('RGBA')
    assert im.size == (512,512) and im.getchannel('A').getextrema() == (0,255)
    pixels = np.array(im, dtype=np.int16); r,g,b,a = (pixels[:,:,n] for n in range(4))
    assert ((r>230)&(b>220)&(g<65)&(a>240)).sum() < 20
assert 'PRESET_BOTTOM_LEFT' in ui and '_make_larva_medallion' in ui
assert 'purchase_mutant_larva(mutant_id, price)' in ui
assert '"larva:" + mutant_id' in manager and 'mutant_catalog.get(mutant_id, {})' in manager
assert '"Common": 20' in shop
assert 'func _legacy_mutant_ids()' in manager and 'shop_larva_only' in manager
assert 'var eligible: Array = _legacy_mutant_ids()' in manager
assert 'var cat_keys: Array = _legacy_mutant_ids()' in manager
print('PASS: thirteen keyed larvae, registered catalog identities, color-correct shop cards, bottom-left badge and purchase routing (static only)')
