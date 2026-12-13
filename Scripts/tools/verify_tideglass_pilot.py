#!/usr/bin/env python3
"""Offline checks for the experimental pilot, not Godot or visual signoff."""
import json
from pathlib import Path
from PIL import Image, ImageChops
root=Path(__file__).resolve().parents[2]; base=root/'Assets/Mutants/TideglassRanger'
rig=json.loads((base/'TideglassRanger_Rig.json').read_text())
settings=json.loads((base/'TideglassRanger_Motion.json').read_text())
parts=rig['parts']; keys=set(parts)|{'root'}; assert len(parts)==7
assert rig['master_size']==[1408,768]
# Every texture is local, has the advertised size and a valid hierarchy.
master=Image.open(base/rig['master']).convert('RGBA');canvas=Image.new('RGBA',master.size)
for name,part in sorted(parts.items(),key=lambda e:e[1]['z']):
 assert part['parent'] in keys and part['parent'] != name
 sprite=Image.open(base/part['image']).convert('RGBA'); assert list(sprite.size)==part['size']
 origin=tuple(a-b for a,b in zip(part['joint_in_master'],part['pivot']))
 canvas.alpha_composite(sprite,origin)
bg=Image.new('RGBA',master.size,(15,21,30,255))
assert ImageChops.difference(Image.alpha_composite(bg,master),Image.alpha_composite(bg,canvas)).getbbox() is None
assert set(settings['animation_files']) == {'idle','flex','hurt','attack_aqua'}
rigscript=(root/'Scripts/Mutants/MutantRig.gd').read_text()
for key,uri in settings['animation_files'].items():
 assert uri in rigscript and uri.startswith('res://')
 clip=json.loads((root/uri[6:]).read_text()); poses=clip['poses'];times=[p['frame'] for p in poses]
 assert len(poses)==115 and len(set(times))==115 and times==sorted(times)
 assert times[0]==0 and times[-1]==clip['frames']
 assert all(set(p['bones'])<=keys for p in poses)
 assert len({json.dumps(p['bones'],sort_keys=True) for p in poses})>=100
 if key=='attack_aqua':
  assert (clip['release'],clip['impact'],clip['recover'])==(33,45,55)
  assert clip['socket']=='spear_arm' and clip['equipment']=='harpoon'
  assert clip['vfx_style']=='tideglass_thrust' and clip['gene']=='Aqua'
shared=json.loads((root/'Assets/Mutants/Shared/AshDefeat.json').read_text())
assert shared['label']=='Shared ash defeat' and 'motions["defeat"]' in rigscript
assert 'TideglassRanger' in (root/'Scripts/Mutants/MutantVisuals.gd').read_text()
assert (root/'Scenes/Dev/TideglassRangerStudio.tscn').is_file()
assert (root/'Scenes/Dev/TideglassRangerCombat.tscn').is_file()
assert '"tideglass_thrust"' in (root/'Scripts/Mutants/AttackVFXComposer.gd').read_text()
# Pilot-only replay path should not add the prototype to persistent catalogs.
for catalog in ('Data/mutants.json','Data/game_data.json'):
 assert not any(e['id']=='mutant_115' for e in json.loads((root/catalog).read_text())['mutants'])
print('PASS: pilot rig, 115 sampled pose times per clip, cues, shared defeat and isolated replay wiring (static only)')
