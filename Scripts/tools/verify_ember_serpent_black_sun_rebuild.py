#!/usr/bin/env python3
"""Static scope, timing and UV arithmetic only; not runtime verification."""
import json,math,subprocess
from pathlib import Path
from motion_files import load_motion
root=Path(__file__).resolve().parents[2];path='Assets/Mutants/EmberSerpent/EmberSerpent_Motion.json'
d=load_motion(root/path);old=json.loads(subprocess.check_output(['git','show','119b65f:'+path],cwd=root))
for n,v in old['animations'].items():
    if n not in ('attack_umbra','attack_aether','attack_terra','hurt'): assert d['animations'][n]==v,n
for n in ('idle','flex','attack_pyro'):
    raw=subprocess.check_output(['git','show',f'119b65f:Assets/Mutants/EmberSerpent/Animations/{n}.json'],cwd=root)
    assert d['animations'][n]==json.loads(raw),n
for k,v in old.items():
    if k not in ('animations','animation_files'): assert d[k]==v,k
c=d['animations']['attack_umbra']
assert (c['frames'],c['fps'],c['release'],c['impact'],c['sustain_end'])==(120,24,48,72,72)
assert (c['gene'],c['delivery'],c['socket'],c['tip'],c['loop'],c['interpolation'])==('Umbra','ranged','jaw',[70,0],False,'linear')
assert [p['frame'] for p in c['poses']]==[0,8,18,29,38,45,48,53,61,72,84,100,110,120]
assert c['poses'][0]['bones']==c['poses'][-1]['bones'] and all(v['angle']==0 for v in c['poses'][0]['bones'].values())
assert all(set(p['bones'])=={'body_3','tail','neck'} for p in c['poses'])
rig=(root/'Scripts/Mutants/MutantRig.gd').read_text()
assert 'preload("'+d['animation_files']['attack_umbra']+'")' in rig
assert 'state in ["idle", "flex", "attack_pyro", "attack_umbra", "attack_aether", "attack_terra", "hurt"]' in rig
assert 'motion_name in ["attack_pyro", "attack_umbra", "attack_aether", "attack_terra"] and bone_name == "jaw"' in rig
assert '(Vector2(1042.0, 320.0) + point) / master_size' in rig
assert 'motions["defeat"] = (SHARED_ASH_DEFEAT.data as Dictionary).duplicate(true)' in rig
fx=(root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
assert 'if _serpent_dark and seconds >= release:' in fx and '_serpent_black_floor(context["feet"], seconds - release)' in fx
assert '_socket.call(release, tip)' in fx and '_serpent_black_projectile(launch, target, reach)' in fx
assert '"feet": to_local(actor.global_position)' in (root/'Scripts/Mutants/AttackVFX.gd').read_text()
assert 'if delivery not in ["melee", "leap"]:\n\t\treturn home' in (root/'Scripts/Mutants/MoveChoreography.gd').read_text()
director=(root/'Scripts/Mutants/AttackDirector.gd').read_text();assert 'and not contact_sent:' in director and 'contact_sent = true' in director
def disp(x,a,b,h):
 m=math.exp(-((x-.48)/.28)**2);t=math.exp(-((x-.14)/.19)**2);v=math.exp(-((x-.83)/.20)**2)
 return m*a*.10+t*b*.09+v*h*.08,m*a*.10+t*b*.08-v*h*.08
minimum=1.0
for p,q in zip(c['poses'],c['poses'][1:]):
 for j in range(5):
  u=j/4
  def angle(n):return math.radians(p['bones'][n]['angle']*(1-u)+q['bones'][n]['angle']*u)
  a,b,h=angle('body_3'),angle('tail'),angle('neck');sx,sy=1112/1225,320/695;x,y=sx,sy
  for _ in range(6):
   dx,dy=disp(x,a,b,h);x,y=sx+dx,sy+dy
  dx,dy=disp(x,a,b,h);assert math.hypot(x-dx-sx,y-dy-sy)<1e-6
  for i in range(41):
   x=i/40;eps=1e-5;det=1-(disp(x+eps,a,b,h)[0]-disp(x,a,b,h)[0])/eps
   minimum=min(minimum,det);assert det>.8
print(f'PASS: split Black Sun, mapped launch, scoped floor ring and sampled UV Jacobian {minimum:.3f} (static only)')
