#!/usr/bin/env python3
"""Structural checks only, not an animated or rendered test."""
import json
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
manifest = root / 'Assets/Mutants/Cheester/Cheester_Motion.json'
data = load_motion(manifest)
clip = data['animations']['hurt']
rig = json.loads((root / 'Assets/Mutants/Cheester/Cheester_Rig.json').read_text())
assert clip['frames'] == 12 and clip['fps'] == 24 and not clip['loop']
assert [p['frame'] for p in clip['poses']] == [0, 2, 4, 7, 9, 12]
assert clip['poses'][0]['bones'] == clip['poses'][-1]['bones'] == {}
assert all(set(p['bones']) <= set(rig['parts']) for p in clip['poses'])
legs = {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r'}
assert all(not legs.intersection(p['bones']) for p in clip['poses'])
assert data['cheester_hurt_reactor'] is True
assert data['animation_files']['hurt'].endswith('/Animations/hurt.json')
loader = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'settings.get("cheester_hurt_reactor", false)' in loader
assert '_cheester_hurt_reactor.call("sample", state, elapsed)' in loader
fx = (root / 'Scripts/Mutants/CheesterHurtReactor.gd').read_text()
assert 'animation_state == "hurt"' in fx and 'visible = _strength > 0.001' in fx
print('PASS: separate hurt clip, planted-leg tracks and scoped reactor flicker (static only)')
