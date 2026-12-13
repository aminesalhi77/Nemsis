"""Offline checks only; not a Godot or visual test."""
import json
from pathlib import Path
from PIL import Image, ImageChops

root = Path(__file__).resolve().parents[2]
base = root / 'Assets/Mutants/RiftBellower'
rig = json.loads((base / 'RiftBellower_Rig.json').read_text())
motion = json.loads((base / 'RiftBellower_Motion.json').read_text())
parts = rig['parts']
assert rig['master_size'] == [1408, 768]
for name, part in parts.items():
    assert part['parent'] == 'root', name
    assert (base / part['image']).is_file(), name
expected = {'idle', 'flex', 'hurt', 'attack_terra', 'attack_aether'}
assert set(motion['animation_files']) == expected
registry = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
for name, resource in motion['animation_files'].items():
    assert resource in registry
    path = root / resource.removeprefix('res://')
    spec = json.loads(path.read_text())
    frames = [p['frame'] for p in spec['poses']]
    assert frames == sorted(frames) and frames[0] == 0 and frames[-1] == spec['frames'], name
    for pose in spec['poses']:
        assert set(pose['bones']) <= set(parts), name
    if name.startswith('attack_'):
        assert 0 <= spec['release'] < spec['impact'] <= spec['frames'], name
        assert spec['socket'] in parts and len(spec['tip']) == 2
        assert spec['gene'] in {'Terra', 'Aether'}
master = Image.open(base / rig['master']).convert('RGBA')
composite = Image.new('RGBA', master.size)
for _, part in sorted(parts.items(), key=lambda entry: entry[1]['z']):
    sprite = Image.open(base / part['image']).convert('RGBA')
    assert list(sprite.size) == part['size']
    origin = tuple(j - p for j, p in zip(part['joint_in_master'], part['pivot']))
    composite.alpha_composite(sprite, origin)
bg = Image.new('RGBA', master.size, (19, 24, 31, 255))
assert ImageChops.difference(Image.alpha_composite(bg, master), Image.alpha_composite(bg, composite)).getbbox() is None
print('PASS: files, clip timings, references and neutral composite; runtime/visual behavior untested')
# The same identity and two rare attacks must resolve through both catalogs,
# the shop larva, the existing visual registry and the shared attack director.
entries = []
for catalog in ('Data/mutants.json', 'Data/game_data.json'):
    data = json.loads((root / catalog).read_text())
    ids = [entry['id'] for entry in data['mutants']]
    assert len(ids) == len(set(ids))
    entries.append(next(entry for entry in data['mutants'] if entry['id'] == 'mutant_114'))
assert entries[0] == entries[1]
entry = entries[0]
assert entry['rarity'] == 'Rare' and entry['genes'] == ['Terra', 'Aether']
assert [move['gene'] for move in entry['gene_attacks']] == entry['genes']
for move in entry['gene_attacks']:
    spec = json.loads((root / motion['animation_files'][move['animation']].removeprefix('res://')).read_text())
    assert spec['gene'] == move['gene'] and spec['delivery'] == move['delivery']
    assert spec['vfx_style'] in {'rift_fault_chime', 'rift_resonant_rift'}
shop = (root / 'Scripts/UI/ShopData.gd').read_text()
assert '"id": "mutant_114", "name": "Rift Bellower"' in shop
assert '"larva": "Larva_RiftBellower.png"' in shop
assert '"Rift Bellower": {' in (root / 'Scenes/shop_ui.gd').read_text()
assert '"RiftBellower": {"id": "mutant_114"' in (root / 'Scripts/Mutants/MutantVisuals.gd').read_text()
assert '_rift_resonance' in (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
larva = Image.open(root / 'Assets/UI/Theme/Larva_RiftBellower.png').convert('RGBA')
assert larva.size == (512, 512) and larva.getchannel('A').getextrema() == (0, 255)
assert (root / 'Scenes/Dev/RiftBellowerStudio.tscn').exists()
print('PASS: synchronized catalogs, rare attack contracts, visual identity, shop and larva (static only)')
