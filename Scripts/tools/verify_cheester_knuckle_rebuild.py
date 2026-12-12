#!/usr/bin/env python3
"""Source/data checks for the selected move; does not execute Godot or render."""
import json
import subprocess
from motion_files import load_motion
from pathlib import Path
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Cheester/Cheester_Motion.json'
now = load_motion(root / path)
base = json.loads(subprocess.check_output(['git', 'show', 'origin/main:' + path], cwd=root))
rig = json.loads((root / 'Assets/Mutants/Cheester/Cheester_Rig.json').read_text())
move = now['animations']['attack_mecha']
assert (move['frames'], move['fps'], move['impact'], move['release']) == (36, 24, 17, 17)
assert (move['delivery'], move['socket'], move['vfx_style']) == ('melee', 'fist_r', 'cheester_reactor_knuckle')
poses = move['poses']
assert [p['frame'] for p in poses] == [0, 5, 11, 14, 17, 20, 26, 31, 36]
assert poses[0]['bones'] == poses[-1]['bones'] == {}
assert all(set(p['bones']) <= set(rig['parts']) for p in poses)
assert all(not ({'hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r'} & set(p['bones'])) for p in poses)
assert all('move' not in p['bones'].get('fist_r', {}) for p in poses)
for name in base['animations']:
    if name not in ('idle', 'flex', 'attack_mecha', 'attack_terra', 'attack_terra', 'hurt'):
        assert now['animations'][name] == base['animations'][name], name
for key in base:
    if key not in ('animations', 'cheester_flex_reactor'):
        assert now[key] == base[key], key
source = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert '_cheese and str(spec.get("vfx_style", "")) == "cheester_reactor_knuckle"' in source
assert 'if seconds >= contact:' in source and '_cheester_knuckle_impact(target, direction, age)' in source
assert 'if _cheester_knuckle:' in source and '_cheester_knuckle_charge' in source and '_cheester_knuckle_trail' in source
assert '"animation": "attack_mecha"' in (root / 'Data/mutants.json').read_text()
print('PASS: selected move scope, contact frame, planted leg tracks and VFX wiring (static only)')
