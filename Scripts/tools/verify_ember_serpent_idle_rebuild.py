#!/usr/bin/env python3
"""Static-only split clip, scope, and sampled continuous UV-map checks."""
import json,math,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2]
path='Assets/Mutants/EmberSerpent/EmberSerpent_Motion.json'
d=load_motion(root/path)
old=json.loads(subprocess.check_output(['git','show','fe6de3e:'+path],cwd=root))
for key,val in old['animations'].items():
    if key not in ('idle','flex','attack_pyro','attack_umbra','attack_aether','attack_terra','hurt'): assert d['animations'][key]==val,key
for key,val in old.items():
    if key!='animations': assert d[key]==val,key
c=d['animations']['idle']
assert (c['frames'],c['fps'],c['loop'],c['interpolation'])==(192,24,True,'linear')
assert [p['frame'] for p in c['poses']]==list(range(0,193,8))
assert c['poses'][0]['bones']==c['poses'][-1]['bones']
assert all('root' not in p['bones'] for p in c['poses'])
assert len({p['bones']['body_3']['angle'] for p in c['poses']})>10
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['idle']+'")' in rig
assert '_art_layer.visible = not idle_visible' in rig and '_serpent_idle_surface.visible = idle_visible' in rig
assert 'var idle_visible: bool = state in ["idle", "flex", "attack_pyro", "attack_umbra", "attack_aether", "attack_terra", "hurt"]' in rig
assert '_serpent_idle_field.call("sample", state, elapsed)' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
field=(root/'Scripts/Mutants/EmberSerpentIdleField.gd').read_text()
assert 'visible = animation_state == "idle"' in field
shader=(root/'Scripts/Shaders/EmberSerpentIdleSurface.gdshader').read_text()
assert 'texture(TEXTURE, source)' in shader and 'mid_wave * 0.10' in shader
# UV map mirrors the shader; test pose intervals and a grid, not visual quality.
def warp(x,y,a,b,c):
    mid=math.exp(-((x-.48)/.28)**2);tail=math.exp(-((x-.14)/.19)**2);head=math.exp(-((x-.83)/.20)**2)
    return x-(mid*a*.10+tail*b*.09+head*c*.08),y-(mid*a*.10+tail*b*.08-head*c*.08)
minimum=1.0
for left,right in zip(c['poses'],c['poses'][1:]):
    for step in range(5):
        t=step/4
        def angle(n): return math.radians(left['bones'][n]['angle']*(1-t)+right['bones'][n]['angle']*t)
        a,b,z=angle('body_3'),angle('tail'),angle('neck')
        for i in range(41):
            x=i/40;y=.5;h=.00001
            u=warp(x,y,a,b,z);vx=warp(x+h,y,a,b,z);vy=warp(x,y+h,a,b,z)
            det=((vx[0]-u[0])*(vy[1]-u[1])-(vx[1]-u[1])*(vy[0]-u[0]))/(h*h)
            minimum=min(minimum,det)
            assert det>.8
print(f'PASS: split continuous idle, non-idle preservation, scoped field and sampled UV Jacobian {minimum:.3f} (static only)')
