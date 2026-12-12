#!/usr/bin/env python3
"""Static checks for one authored personality animation, not visual proof."""
import json
import subprocess
from motion_files import load_motion
from pathlib import Path
root = Path(__file__).resolve().parents[2]
rel = 'Assets/Mutants/Cheester/Cheester_Motion.json'
now = load_motion(root / rel)
base = json.loads(subprocess.check_output(['git', 'show', 'origin/main:' + rel], cwd=root))
rig = json.loads((root / 'Assets/Mutants/Cheester/Cheester_Rig.json').read_text())
clip = now['animations']['flex']
poses = clip['poses']
assert clip['frames'] == 72 and clip['fps'] == 24 and not clip['loop']
assert [p['frame'] for p in poses] == [0, 8, 20, 29, 38, 46, 58, 65, 72]
assert poses[0]['bones'] == poses[-1]['bones'] == {}
assert all(set(p['bones']) <= set(rig['parts']) for p in poses)
assert all(not ({'hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r'} & set(p['bones'])) for p in poses)
assert min(p['bones'].get('forearm_r', {}).get('angle', 0) for p in poses) < -30
assert now['cheester_flex_reactor'] is True
for name in base['animations']:
    if name not in ('flex', 'attack_mecha', 'attack_terra', 'hurt'):
        assert now['animations'][name] == base['animations'][name], name
for key in base:
    if key != 'animations':
        assert now[key] == base[key], key
source = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'settings.get("cheester_flex_reactor", false)' in source
assert 'effect.call("sample", state, elapsed)' in source
fx = (root / 'Scripts/Mutants/CheesterFlexReactor.gd').read_text()
assert 'if animation_state == "flex"' in fx and 'visible = _strength > 0.001' in fx
print('PASS: Cheester personality timing, planted legs, scoped effect, unrelated clips unchanged (static only)')
