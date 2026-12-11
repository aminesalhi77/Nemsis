#!/usr/bin/env python3
"""Offline data/art/scope checks. NOT an engine rendering/animation approval.
Run separately from the Godot tests; requires Pillow/numpy.
"""
import json
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image

from check_cheester_runtime import functions

ROOT = Path(__file__).resolve().parents[2]
BASELINE = '2bc344e'
GENES = {'Pyro', 'Aqua', 'Terra', 'Aether', 'Umbra', 'Mecha', 'Prism'}
GENE_COUNTS = {'Common': 1, 'Rare': 2, 'Epic': 3, 'Legendary': 4}
NEW_LARVA_IDS = {f'mutant_{i:03}' for i in range(101, 111)} - {'mutant_108'}


def before(path):
    return subprocess.check_output(['git', 'show', f'{BASELINE}:{path}'], cwd=ROOT, text=True)


def main():
    for path in ['Data/mutants.json', 'Data/game_data.json']:
        old = json.loads(before(path))
        new = json.loads((ROOT/path).read_text())
        old_entries = {m['id']: m for m in old['mutants']}
        entries = {m['id']: m for m in new['mutants']}
        assert len(entries) == len(new['mutants']), 'duplicate catalog identity'
        # One new mutant since the baseline (mutant_011), plus the rigged
        # Epic review entry mutant_072.
        added = len([i for i in {'mutant_011', 'mutant_072'} | NEW_LARVA_IDS if i not in old_entries])
        assert len(entries) == len(old_entries) + added, (len(entries), len(old_entries))
        for key in old:
            if key == 'mutants':
                continue
            if key == 'rigged_mutants':
                # Only a new rigged review entry may be added; every approved
                # registration must stay byte-identical.
                for prefix, entry in old[key].items():
                    assert new[key].get(prefix) == entry, (path, prefix)
                assert set(new[key]) - set(old[key]) <= {'WolfskinWarden'}, (path, set(new[key]) - set(old[key]))
                continue
            assert new[key] == old[key], (path, key)
        for identity, mutant in entries.items():
            if identity not in {'mutant_011', 'mutant_063', 'mutant_072'} | NEW_LARVA_IDS:
                assert mutant == old_entries[identity], identity
                continue
            if identity in old_entries:
                for key in old_entries[identity]:
                    if key not in {'rarity', 'lore'}:
                        assert mutant[key] == old_entries[identity][key], (identity, key)
            if (path.endswith('game_data.json') and identity not in NEW_LARVA_IDS) or 'genes' not in mutant:
                # The gene contract lives in the catalog only; game_data is the
                # trimmed runtime copy and never carries gene data.
                continue
            genes = mutant['genes']
            moves = mutant['gene_attacks']
            assert set(genes) <= GENES and len(set(genes)) == len(genes)
            assert len(genes) == GENE_COUNTS[mutant['rarity']] == len(moves)
            assert [move['gene'] for move in moves] == genes
            assert all(move['status'] in {'animated'} for move in moves)
        assert entries['mutant_011']['rarity'] == 'Rare'
        assert entries['mutant_011']['genes'] == ['Mecha', 'Terra']
        assert entries['mutant_063']['genes'] == ['Prism', 'Umbra', 'Aether', 'Terra']
        assert any(m.get('equipment') == 'sword' for m in entries['mutant_063']['gene_attacks'])
        if path.endswith('mutants.json'):
            warden = entries['mutant_072']
            assert warden['rarity'] == 'Epic' and warden['genes'] == ['Terra', 'Umbra', 'Aether']
            assert warden['sheet_prefix'] == 'WolfskinWarden'
        print(f'PASS: {path} identities, Nemsis genes/rarity counts, equipment contract; other catalog entries unchanged')
    # A narrow save migration, not a new save schema/progression system.
    old_functions = functions(before('GameManager.gd'))
    new_functions = functions((ROOT/'GameManager.gd').read_text())
    for name, body in old_functions.items():
        changed = new_functions[name]
        if name == '_seed_starting_mutants':
            assert 'and not bool(info.get("shop_larva_only", false))' in changed
            changed = changed.replace(' and not bool(info.get("shop_larva_only", false))', '')
        if name == '_roll_new_daily_deal':
            changed = changed.replace('\tvar eligible: Array = _legacy_mutant_ids()\n', '')
            changed = changed.replace('if is_egg and not eligible.is_empty():', 'if is_egg and not mutant_catalog.is_empty():')
            changed = changed.replace('var keys: Array = eligible', 'var keys: Array = mutant_catalog.keys()')
        if name == '_create_mutant_instance':
            changed = changed.replace('\t_sync_reviewed_identity(inst, tpl_id)\n', '')
        if name in ('has_placed_building_type', 'get_inventory_count', 'purchase_mutant_larva'):
            changed = body  # added this cycle by the shop rebuild
        if name == 'use_inventory_item':
            guard = ('\t# Buildings and larvae require dedicated placement/breeder flows. Never let\n'
                     '\t# the legacy unknown-item fallback consume them before those flows exist.\n'
                     '\tif item_id.begins_with("building:") or item_id.begins_with("larva:"):\n'
                     '\t\tpurchase_failed.emit("This item will be usable from the future inventory interface.")\n'
                     '\t\treturn ""\n')
            assert guard in changed, 'missing inventory safety guard'
            changed = changed.replace(guard, '', 1)
        if name == 'apply_loaded_save_data':
            changed = changed.replace('var cat_keys: Array = _legacy_mutant_ids()', 'var cat_keys: Array = mutant_catalog.keys()')
            changed = changed.replace('\t\t\t\t\t_sync_reviewed_identity(m_dict, tid)\n', '')
        assert changed == body, f'Unexpected gameplay/progression change: GameManager:{name}'
    for path in ['TurnManager.gd', 'Scripts/Managers/SaveManager.gd']:
        assert (ROOT/path).read_text() == before(path), path
    print(f'PASS: all {len(old_functions)} existing GameManager functions unchanged except metadata hooks, shop-only pool guards and the guarded future inventory items; TurnManager/SaveManager unchanged')
    base = ROOT/'Assets/Mutants/CrystallineSovereign'
    rig = json.loads((base/'Sovereign_Rig.json').read_text())
    motion = json.loads((base/'Sovereign_Motion.json').read_text())
    parts = rig['parts']
    assert len(parts) == 21 and parts['sword']['parent'] == 'hand_l'
    master = Image.open(base/rig['master']).convert('RGBA')
    assembled = Image.new('RGBA', master.size)
    for name, part in sorted(parts.items(), key=lambda pair: pair[1]['z']):
        art = Image.open(base/part['image']).convert('RGBA')
        assert art.size == tuple(part['size'])
        assert Path(str(base/part['image'])+'.import').exists()
        origin = tuple(int(j-p) for j, p in zip(part['joint_in_master'], part['pivot']))
        assembled.alpha_composite(art, origin)
    expected = np.array(master)[:, :, 3] > 128
    actual = np.array(assembled)[:, :, 3] > 128
    iou = (expected & actual).sum() / (expected | actual).sum()
    assert iou >= .999 and not (expected & ~actual).any(), iou
    print(f'PASS: dragon neutral cutout silhouette IoU {iou:.4f}, no uncovered master pixels (offline only)')
    bones = set(parts) | {'root'}
    for key, spec in motion['animations'].items():
        frames = [p['frame'] for p in spec['poses']]
        assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames']
        for pose in spec['poses']:
            assert set(pose['bones']) <= bones
        if key.startswith('attack'):
            assert spec['impact'] in frames and spec['gene'] in GENES
            assert spec['delivery'] in {'melee', 'ranged', 'leap', 'ground_wave'}
    for name in ['Cheester/Cheester_Motion.json', 'CrystallineSovereign/Sovereign_Motion.json']:
        spec = json.loads((ROOT/'Assets/Mutants'/name).read_text())['animations']['defeat']['breakup']
        assert spec['pile'] and spec['spread_limit'] == .14
    print('PASS: authored motion keys/contacts, explicit attack deliveries and compact-pile settings')
    # Wolfskin Warden: same cutout and motion contract as the two reviewed rigs,
    # plus a bone hierarchy that the runtime can always resolve (every parent
    # must be a real part or the engine's root, or MutantRig.build() aborts).
    base = ROOT/'Assets/Mutants/WolfskinWarden'
    rig = json.loads((base/'WolfskinWarden_Rig.json').read_text())
    motion = json.loads((base/'WolfskinWarden_Motion.json').read_text())
    parts = rig['parts']
    assert parts['sword']['parent'] == 'hand_l', 'sword must follow the weapon hand'
    assert parts['wolf_cowl']['parent'] == 'head', 'cowl must be part of the head'
    for name, part in parts.items():
        assert part['parent'] == 'root' or part['parent'] in parts, (name, part['parent'])
        assert Path(str(base/part['image'])+'.import').exists(), name
    master = Image.open(base/rig['master']).convert('RGBA')
    assembled = Image.new('RGBA', master.size)
    for name, part in sorted(parts.items(), key=lambda pair: pair[1]['z']):
        art = Image.open(base/part['image']).convert('RGBA')
        assert art.size == tuple(part['size'])
        origin = tuple(int(j-p) for j, p in zip(part['joint_in_master'], part['pivot']))
        assembled.alpha_composite(art, origin)
    expected = np.array(master)[:, :, 3] > 128
    actual = np.array(assembled)[:, :, 3] > 128
    iou = (expected & actual).sum() / (expected | actual).sum()
    assert iou >= .999 and not (expected & ~actual).any(), iou
    bones = set(parts) | {'root'}
    for key, spec in motion['animations'].items():
        frames = [p['frame'] for p in spec['poses']]
        assert frames == sorted(set(frames)) and frames[0] == 0 and frames[-1] == spec['frames'], key
        for pose in spec['poses']:
            assert set(pose['bones']) <= bones, (key, set(pose['bones']) - bones)
        if key.startswith('attack'):
            assert spec['impact'] in frames and spec['gene'] in GENES, key
            assert spec['delivery'] in {'melee', 'ranged', 'leap', 'ground_wave'}, key
            assert spec['socket'] in bones, key
            for timing in ('release', 'trail_start', 'trail_end'):
                if timing in spec:
                    assert spec[timing] in frames, (key, timing)
    assert motion['animations']['defeat']['breakup']['pile']
    assert motion['animations']['defeat']['breakup']['spread_limit'] == .14
    print(f'PASS: wolf warden neutral cutout IoU {iou:.4f}, resolvable parents, '
          f'{len(parts)} parts, {len(motion["animations"])} clips (offline only)')
    print('Offline checks only: run test_mutant_presentations.gd and review both studios in Godot.')


if __name__ == '__main__':
    main()
