#!/usr/bin/env python3
"""Offline structural and rest-pivot alpha audit; not a runtime or visual test."""
import json,subprocess
from pathlib import Path
from PIL import Image
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/WolfskinWarden/WolfskinWarden_Motion.json'
cur=load_motion(root/path)
prior=json.loads(subprocess.check_output(['git','show','5ba056c:'+path],cwd=root))
for name,spec in prior['animations'].items():
    if name not in ('idle', 'flex', 'attack_terra', 'attack_umbra', 'attack_aether', 'hurt'): assert cur['animations'][name]==spec,name
for key in prior:
    if key!='animations': assert cur[key]==prior[key],key
clip=cur['animations']['idle']
assert (clip['frames'],clip['fps'],clip['loop'],clip['interpolation'])==(96,16,True,'linear')
assert [p['frame'] for p in clip['poses']]==[0,12,24,36,48,60,72,84,96]
assert clip['poses'][0]['bones']==clip['poses'][-1]['bones']=={}
base=root/'Assets/Mutants/WolfskinWarden'
parts=json.loads((base/'WolfskinWarden_Rig.json').read_text())['parts']
assert parts['sword']['parent']=='hand_l' and parts['wolf_cowl']['parent']=='head' and parts['pelt']['parent']=='torso'
for p in clip['poses']:
    assert set(p['bones'])<=set(parts)
    assert not set(p['bones']) & {'root','hip','thigh_l','thigh_r','shin_l','shin_r','boot_l','boot_r','sword','wolf_cowl'}
    assert all(abs(v.get('angle',0))<=1 for v in p['bones'].values())
uri=cur['animation_files']['idle'];loader=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+uri+'")' in loader and 'settings.get("warden_idle_mist", false)' in loader
assert '_warden_idle_mist.call("sample", state, elapsed)' in loader
fx=(root/'Scripts/Mutants/WardenIdleMist.gd').read_text()
assert 'visible = animation_state == "idle"' in fx and '6.0' in fx
images={n:Image.open(base/v['image']).convert('RGBA').getchannel('A') for n,v in parts.items()}
def alpha(n,x,y):
    part=parts[n]; ox,oy=(part['joint_in_master'][i]-part['pivot'][i] for i in (0,1)); x-=ox;y-=oy;im=images[n]
    return im.getpixel((x,y)) if 0<=x<im.width and 0<=y<im.height else 0
warnings=[]
for name in ('head','wolf_cowl','pelt','upper_arm_l','forearm_l','hand_l','sword','upper_arm_r','forearm_r','hand_r'):
    p=parts[name]; parent=p['parent'];x,y=p['joint_in_master']
    count=sum(alpha(name,px,py)>96 and alpha(parent,px,py)>96 for py in range(y-30,y+31) for px in range(x-30,x+31))
    if count==0:warnings.append(name)
print('PASS: split idle, planted legs, hierarchy, scoped mist, unchanged other clips (static only)')
print('WARN: no alpha overlap near configured pivot:', ', '.join(warnings) or 'none')
print('NOTE: this does not establish in-motion continuity or visual quality.')
