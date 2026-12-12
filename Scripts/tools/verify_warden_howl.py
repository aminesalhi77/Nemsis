#!/usr/bin/env python3
"""Static structural tests only, not engine playback or visual approval."""
import json,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/WolfskinWarden/WolfskinWarden_Motion.json'
cur=load_motion(root/path)
prior=json.loads(subprocess.check_output(['git','show','ce070cf:'+path],cwd=root))
for n,spec in prior['animations'].items():
    if n not in ('attack_umbra', 'attack_aether', 'hurt'): assert cur['animations'][n]==spec,n
for n in ('idle','flex','attack_terra'):
    old=json.loads(subprocess.check_output(['git','show','ce070cf:Assets/Mutants/WolfskinWarden/Animations/'+n+'.json'],cwd=root))
    assert cur['animations'][n]==old,n
clip=cur['animations']['attack_umbra']
assert (clip['frames'],clip['fps'],clip['release'],clip['impact'],clip['sustain_end'])==(64,24,24,34,42)
assert (clip['gene'],clip['delivery'],clip['socket'],clip['tip'],clip['vfx_style'])==('Umbra','ranged','head',[-100,-150],'warden_wolfsbane_howl')
assert [p['frame'] for p in clip['poses']]==[0,8,16,20,24,34,42,48,56,64]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
rig=json.loads((root/'Assets/Mutants/WolfskinWarden/WolfskinWarden_Rig.json').read_text())['parts']
assert rig['wolf_cowl']['parent']=='head' and rig['head']['parent']=='torso' and rig['sword']['parent']=='hand_l'
for p in clip['poses']:
    assert set(p['bones'])<=set(rig)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword','wolf_cowl'}
    assert abs(p['bones'].get('head',{}).get('angle',0))<=6
    assert abs(p['bones'].get('pelt',{}).get('angle',0))<=2
uri=cur['animation_files']['attack_umbra']
assert 'preload("'+uri+'")' in (root/'Scripts/Mutants/MutantRig.gd').read_text()
s=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'str(context["identity"]) == "WolfskinWarden" and str(spec.get("vfx_style", "")) == "warden_wolfsbane_howl"' in s
for call in ('_warden_howl_charge(muzzle','_warden_howl_wave(muzzle, target, reach, fade)','_warden_howl_impact(target, direction, age)'): assert call in s
assert 'if seconds >= contact:' in s and 'var u: float = reach *' in s
catalog=json.loads((root/'Data/mutants.json').read_text())['mutants'];w=next(m for m in catalog if m['id']=='mutant_072')
assert w['rarity']=='Epic' and [a['animation'] for a in w['gene_attacks']]==['attack_terra','attack_umbra','attack_aether']
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in (root/'Scripts/Mutants/MoveChoreography.gd').read_text()
assert 'contact_sent = true' in (root/'Scripts/Mutants/AttackDirector.gd').read_text()
print('PASS: Warden scoped ranged howl, contact, parentage and preserved other clips (static only)')
