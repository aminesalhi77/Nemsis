#!/usr/bin/env python3
"""Static hurt, scope and UV arithmetic checks; not runtime validation."""
import json,math,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/EmberSerpent/EmberSerpent_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','d8ba8e2:'+path],cwd=root))
for n,v in old['animations'].items():
    if n!='hurt': assert d['animations'][n]==v,n
for n in ('idle','flex','attack_pyro','attack_umbra','attack_aether','attack_terra'):
    raw=subprocess.check_output(['git','show',f'd8ba8e2:Assets/Mutants/EmberSerpent/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['hurt']
assert (c['frames'],c['fps'],c['loop'],c['interpolation'])==(24,24,False,'linear')
assert [p['frame'] for p in c['poses']]==[0,2,4,7,10,14,18,21,24]
assert c['poses'][0]['bones']==c['poses'][-1]['bones'] and all(v['angle']==0 for v in c['poses'][0]['bones'].values())
assert all(set(p['bones'])=={'body_3','tail','neck'} for p in c['poses'])
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['hurt']+'")' in rig
assert 'state in ["idle", "flex", "attack_pyro", "attack_umbra", "attack_aether", "attack_terra", "hurt"]' in rig
assert '_serpent_hurt_sparks.call("sample", state, elapsed)' in rig
assert '_serpent_hurt_sparks.position = _serpent_flex_cinder.position' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/EmberSerpentHurtSparks.gd').read_text()
assert 'visible = animation_state == "hurt"' in fx and 'smoothstep(.05, .65, elapsed)' in fx
controller=(root/'Scripts/Managers/CombatVisualController.gd').read_text()
assert 'def_anim.play_animation(CombatSpriteAnimator.STATE_HURT)' in controller and 'def_anim.play_animation(CombatSpriteAnimator.STATE_DIE)' in controller
def disp(x,a,b,h):
 m=math.exp(-((x-.48)/.28)**2);t=math.exp(-((x-.14)/.19)**2);v=math.exp(-((x-.83)/.20)**2)
 return m*a*.10+t*b*.09+v*h*.08,m*a*.10+t*b*.08-v*h*.08
minimum=1.0
for p,q in zip(c['poses'],c['poses'][1:]):
 for j in range(5):
  u=j/4
  def angle(n):return math.radians(p['bones'][n]['angle']*(1-u)+q['bones'][n]['angle']*u)
  a,b,h=angle('body_3'),angle('tail'),angle('neck');sx,sy=1145/1225,310/695;x,y=sx,sy
  for _ in range(6):
   dx,dy=disp(x,a,b,h);x,y=sx+dx,sy+dy
  dx,dy=disp(x,a,b,h);assert math.hypot(x-dx-sx,y-dy-sy)<1e-6
  for i in range(41):
   x=i/40;eps=1e-5;det=1-(disp(x+eps,a,b,h)[0]-disp(x,a,b,h)[0])/eps
   minimum=min(minimum,det);assert det>.8
print(f'PASS: split hurt, mapped sparks, shared defeat and sampled UV Jacobian {minimum:.3f} (static only)')
