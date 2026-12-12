#!/usr/bin/env python3
"""Static-only attack contract; runtime and visual review remain necessary."""
import json, subprocess
from pathlib import Path
from motion_files import load_motion
root = Path(__file__).resolve().parents[2]
path = 'Assets/Mutants/Pyro/Pyro_Motion.json'
d = load_motion(root / path)
old = json.loads(subprocess.check_output(['git', 'show', '195752b:' + path], cwd=root))
for name, clip in old['animations'].items():
    if name not in ('attack_pyro', 'hurt'): assert d['animations'][name] == clip, name
for name in ('idle', 'flex'):
    raw = subprocess.check_output(['git', 'show', f'195752b:Assets/Mutants/Pyro/Animations/{name}.json'], cwd=root)
    assert d['animations'][name] == json.loads(raw), name
for key, value in old.items():
    if key not in ('animations', 'animation_files'): assert d[key] == value, key
c = d['animations']['attack_pyro']
assert (c['frames'], c['fps'], c['release'], c['impact'], c['sustain_end']) == (52, 24, 17, 28, 33)
assert (c['label'], c['gene'], c['delivery'], c['socket'], c['tip'], c['loop'], c['vfx_style']) == ('Cinder Cast', 'Pyro', 'ranged', 'orb', [0, -30], False, 'pyro_cinder_cast')
assert [p['frame'] for p in c['poses']] == [0, 6, 12, 16, 17, 21, 25, 28, 33, 40, 46, 52]
assert c['poses'][0]['bones'] == c['poses'][-1]['bones'] == {}
for pose in c['poses']:
    assert set(pose['bones']) <= {'head', 'jaw', 'arm_l', 'arm_r', 'tail', 'orb'}
    assert all(abs(track['angle']) <= (8 if name == 'jaw' else 5) for name, track in pose['bones'].items())
parts = json.loads((root / 'Assets/Mutants/Pyro/Pyro_Rig.json').read_text())['parts']
assert parts['orb']['parent'] == 'arm_r' and parts['arm_r']['parent'] == 'torso' and parts['jaw']['parent'] == 'head'
rig = (root / 'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("' + d['animation_files']['attack_pyro'] + '")' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx = (root / 'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if str(context["identity"]) == "Pyro" and str(spec.get("vfx_style", "")) == "pyro_cinder_cast" and seconds >= release:' in fx
assert '_pyro_cinder_floor(context["feet"], seconds - release)' in fx
assert '_pyro_cinder_front(muzzle.lerp(target, reach), direction, fade)' in fx
assert 'vfx_style' not in d['animations']['attack']
assert '"feet": to_local(actor.global_position)' in (root / 'Scripts/Mutants/AttackVFX.gd').read_text()
move = (root / 'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in move
director = (root / 'Scripts/Mutants/AttackDirector.gd').read_text()
assert 'and not contact_sent:' in director and 'contact_sent = true' in director
catalog = json.loads((root / 'Data/mutants.json').read_text())
# The roster references this exact catalog animation and ranged delivery.
assert any(a.get('id') == 'cinder_cast' and a.get('animation') == 'attack_pyro' and a.get('delivery') == 'ranged' for m in catalog['mutants'] for a in m.get('gene_attacks', []))
print('PASS: split Cinder Cast, scoped cinder arcs, preserved fallback and ranged contact contract (static only)')
