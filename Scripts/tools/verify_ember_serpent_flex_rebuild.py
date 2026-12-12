#!/usr/bin/env python3
"""Offline source and UV arithmetic checks, not engine or visual validation."""
import json,math,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/EmberSerpent/EmberSerpent_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','dc09789:'+path],cwd=root))
for key,val in old['animations'].items():
    if key not in ('flex','attack_pyro','attack_umbra','attack_aether','attack_terra','hurt'): assert d['animations'][key]==val,key
raw=subprocess.check_output(['git','show','dc09789:Assets/Mutants/EmberSerpent/Animations/idle.json'],cwd=root)
assert d['animations']['idle']==json.loads(raw)
for key,val in old.items():
    if key not in ('animations','animation_files'): assert d[key]==val,key
c=d['animations']['flex']
assert (c['frames'],c['fps'],c['loop'],c['personality'],c['interpolation'])==(120,24,False,True,'linear')
assert [p['frame'] for p in c['poses']]==[0,12,24,36,48,54,66,78,90,102,120]
assert all(v['angle']==0 for v in c['poses'][0]['bones'].values()) and c['poses'][0]['bones']==c['poses'][-1]['bones']
assert all(set(p['bones'])=={'body_3','tail','neck'} for p in c['poses'])
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['flex']+'")' in rig
assert 'var idle_visible: bool = state in ["idle", "flex", "attack_pyro", "attack_umbra", "attack_aether", "attack_terra", "hurt"]' in rig
assert '_serpent_flex_cinder.call("sample", state, elapsed)' in rig
assert 'Vector2(1145.0, 310.0) / master_size' in rig and 'for step in range(6)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/EmberSerpentCinder.gd').read_text()
assert 'visible = animation_state == "flex"' in fx and 'smoothstep(.8, 1.15, elapsed)' in fx
# Inverse mapping and Jacobian mirror the shader and runtime calculation.
def displacement(x,a,b,h):
    m=math.exp(-((x-.48)/.28)**2);t=math.exp(-((x-.14)/.19)**2);v=math.exp(-((x-.83)/.20)**2)
    return (m*a*.10+t*b*.09+v*h*.08,m*a*.10+t*b*.08-v*h*.08)
minimum=1.0
for left,right in zip(c['poses'],c['poses'][1:]):
    for step in range(5):
        f=step/4
        def angle(n): return math.radians(left['bones'][n]['angle']*(1-f)+right['bones'][n]['angle']*f)
        a,b,h=angle('body_3'),angle('tail'),angle('neck')
        sx,sy=1145/1225,310/695;x,y=sx,sy
        for _ in range(6):
            dx,dy=displacement(x,a,b,h);x,y=sx+dx,sy+dy
        dx,dy=displacement(x,a,b,h)
        assert math.hypot(x-dx-sx,y-dy-sy)<1e-6
        for i in range(41):
            x=i/40;eps=.00001
            v=displacement(x,a,b,h)[0];v2=displacement(x+eps,a,b,h)[0]
            det=1-(v2-v)/eps;minimum=min(minimum,det);assert det>.8
print(f'PASS: split flex, preserved clips, scoped cinder, sampled inverse and UV Jacobian {minimum:.3f} (static only)')
