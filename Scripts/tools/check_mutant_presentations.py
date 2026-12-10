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


def before(path):
    return subprocess.check_output(['git', 'show', f'{BASELINE}:{path}'], cwd=ROOT, text=True)


def main():
    for path in ['Data/mutants.json', 'Data/game_data.json']:
        old = json.loads(before(path))
        new = json.loads((ROOT/path).read_text())
        old_entries = {m['id']: m for m in old['mutants']}
        entries = {m['id']: m for m in new['mutants']}
        assert len(entries) == len(new['mutants']), 'duplicate catalog identity'
        assert len(entries) == len(old_entries) + (0 if 'mutant_011' in old_entries else 1)
        for key in old:
            if key != 'mutants':
                assert new[key] == old[key], (path, key)
        for identity, mutant in entries.items():
            if identity not in {'mutant_011', 'mutant_063'}:
                assert mutant == old_entries[identity], identity
                continue
            if identity in old_entries:
                for key in old_entries[identity]:
                    if key not in {'rarity', 'lore'}:
                        assert mutant[key] == old_entries[identity][key], (identity, key)
            genes = mutant['genes']
            moves = mutant['gene_attacks']
            assert set(genes) <= GENES and len(set(genes)) == len(genes)
            assert len(genes) == GENE_COUNTS[mutant['rarity']] == len(moves)
            assert [move['gene'] for move in moves] == genes
            assert all(move['status'] in {'planned', 'presentation_only'} for move in moves)
        assert entries['mutant_011']['rarity'] == 'Rare'
        assert entries['mutant_011']['genes'] == ['Mecha', 'Terra']
        assert entries['mutant_063']['genes'] == ['Prism', 'Umbra', 'Aether', 'Terra']
        assert any(m.get('equipment') == 'sword' for m in entries['mutant_063']['gene_attacks'])
        print(f'PASS: {path} identities, Nemsis genes/rarity counts, equipment contract; other catalog entries unchanged')
    # A narrow save migration, not a new save schema/progression system.
    old_functions = functions(before('GameManager.gd'))
    new_functions = functions((ROOT/'GameManager.gd').read_text())
    for name, body in old_functions.items():
        changed = new_functions[name]
        if name == '_create_mutant_instance':
            changed = changed.replace('\t_sync_reviewed_identity(inst, tpl_id)\n', '')
        if name == 'apply_loaded_save_data':
            changed = changed.replace('\t\t\t\t\t_sync_reviewed_identity(m_dict, tid)\n', '')
        assert changed == body, f'Unexpected gameplay/progression change: GameManager:{name}'
    for path in ['TurnManager.gd', 'Scripts/Managers/SaveManager.gd']:
        assert (ROOT/path).read_text() == before(path), path
    print(f'PASS: all {len(old_functions)} existing GameManager functions unchanged except two metadata hooks; TurnManager/SaveManager unchanged')
    base = ROOT/'Assets/Mutants/CrystallineSovereign'
    rig = json.loads((base/'Sovereign_Rig.json').read_text())
    motion = json.loads((base/'Sovereign_Motion.json').read_text())
    parts = rig['parts']
    assert len(parts) == 20 and parts['sword']['parent'] == 'hand_l'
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
    print('Offline checks only: run test_mutant_presentations.gd and review both studios in Godot.')


if __name__ == '__main__':
    main()
