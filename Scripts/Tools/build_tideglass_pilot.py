"""Generate an experimental pilot rig and dense procedural poses.

Requires Pillow and NumPy. These are sampled, scripted poses, not 115
individually hand-authored drawings. Run from the repository root.
"""
import json, math
import numpy as np
from pathlib import Path
from PIL import Image
root=Path('Assets/Mutants/TideglassRanger');parts=root/'Parts'; parts.mkdir(exist_ok=True); (root/'Animations').mkdir(exist_ok=True)
# Extract magenta from independently generated part references. This is a
# provisional matte and must be inspected on light and dark backgrounds.
prepared = {}
for name in ('Head', 'Torso', 'Tail', 'Leg', 'ArmSpear', 'ArmFreeFixed'):
 im=Image.open(root/'Source'/(name+'.png')).convert('RGBA')
 a=np.asarray(im).copy().astype(np.float32)
 r,g,b=a[:,:,0],a[:,:,1],a[:,:,2]
 score=np.minimum((r-g-45)/90,(b-g-45)/90)
 a[:,:,3]=255*(1-np.clip(score,0,1))
 keyed=Image.fromarray(a.clip(0,255).astype('uint8'),'RGBA')
 box=keyed.getchannel('A').point(lambda value: 255 if value>16 else 0).getbbox()
 if box is None: raise ValueError('empty extracted part: '+name)
 prepared[name]=keyed.crop(box)
def dump(p,obj): p.write_text(json.dumps(obj,indent=2)+'\n')
# Prepared independent generated components, not a partition of the master art.
items=[
 ('tail','Tail',(80,310,650,255),(665,460),'root',0),
 ('leg_r','Leg',(825,430,180,300),(885,500),'root',1),
 ('leg_l','Leg',(610,445,180,300),(700,515),'root',2),
 ('spear_arm','ArmSpear',(850,260,475,250),(945,300),'torso',3),
 ('torso','Torso',(575,75,395,565),(780,440),'root',4),
 ('arm_free','ArmFreeFixed',(625,290,260,140),(675,320),'torso',5),
 ('head','Head',(755,60,240,250),(875,250),'torso',6)]
manifest={}; master=Image.new('RGBA',(1408,768))
for name,source,(x,y,w,h),(jx,jy),parent,z in items:
 im=prepared[source].convert('RGBA').resize((w,h),Image.Resampling.LANCZOS);im.save(parts/(name+'.png'));master.alpha_composite(im,(x,y))
 manifest[name]={'image':f'Parts/{name}.png','parent':parent,'z':z,'size':[w,h],'pivot':[jx-x,jy-y],'joint_in_master':[jx,jy]}
master.save(root/'TideglassRanger_Keyed.png')
dump(root/'TideglassRanger_Rig.json',{'name':'TideglassRanger','master':'TideglassRanger_Keyed.png','master_size':[1408,768],'parts':manifest})
files={name:f'res://Assets/Mutants/TideglassRanger/Animations/{name}.json' for name in ('idle','flex','hurt','attack_aqua')}
dump(root/'TideglassRanger_Motion.json',{'version':1,'blink_eyes':[[126,76,16,13]],'blink_lid_color':'398b8c','animations':{},'animation_files':files})
def S(t):t=max(0,min(1,t));return t*t*(3-2*t)
def B(t,a,b,c,d):return S((t-a)/(b-a))*(1-S((t-c)/(d-c)))
def clean(x):return round(x,4)
def make_pose(frame, values):
 bones={}
 for name,(ang,x,y) in values.items():
  bones[name]={'angle':clean(ang),'move':[clean(x),clean(y)]}
 return {'frame':frame,'bones':bones}
def idle(i):
 t=i/114; cyc=2*math.pi*t
 breath=math.sin(cyc*2); shift=math.sin(cyc); look=math.sin(cyc*2+0.7)-math.sin(.7)
 return {'torso':(1.0*shift, 3*shift, -2*(1-math.cos(cyc*2))), 'head':(-1.4*shift+.5*look,0,0),'arm_free':(-1.4*shift+breath*.5,0,0),'spear_arm':(.8*shift-.4*breath,0,0),'tail':(-2.5*math.sin(cyc-.45)-2.5*math.sin(.45),0,0),'leg_l':(-.5*shift,0,0),'leg_r':(.5*shift,0,0)}
def flex(i):
 # Looks back at the reservoir, inspects the harpoon and listens for bubbles.
 t=i/114; turn=B(t,.06,.28,.48,.72); inspect=B(t,.35,.56,.69,.94);tail=B(t,.1,.3,.68,.98)
 return {'torso':(-3.5*turn+1.2*inspect,-4*turn,2*turn),'head':(-8*turn+4*inspect,0,0),'arm_free':(-7*turn+4*inspect,0,0),'spear_arm':(3*inspect,0,0),'tail':(5*tail*math.sin(10*t),0,0),'leg_l':(-1*turn,0,0),'leg_r':(.7*turn,0,0)}
def hurt(i):
 t=i/114; recoil=B(t,0,.08,.18,.55); stagger=B(t,.1,.3,.42,.85); lag=B(t,.06,.18,.52,.96)
 return {'torso':(-8*recoil+3*stagger,-12*recoil+3*stagger,5*recoil),'head':(-11*recoil+4*stagger,0,0),'arm_free':(9*recoil-4*lag,0,0),'spear_arm':(-7*recoil+3*lag,0,0),'tail':(7*lag*math.sin(8*t),0,0),'leg_l':(1*recoil,0,0),'leg_r':(-1.2*recoil,0,0)}
def attack(i):
 # 0–25 anticipation, 25–45 drive, 45–55 contact hold, 55–114 settle.
 wind=S(i/25); strike=S((i-25)/20); recover=S((i-55)/59); wind*=1-strike; hold=strike*(1-recover)
 tail_phase=B(i,8,32,58,108)
 return {'torso':(-4*wind+6*hold,-12*wind+20*hold,4*wind+2*hold),'head':(3*wind-5*hold,0,0),'spear_arm':(-12*wind+18*hold,0,0),'arm_free':(5*wind-7*hold,0,0),'tail':(5*tail_phase*math.sin(i*.09),0,0),'leg_l':(1.5*wind-1*hold,0,0),'leg_r':(-1*wind+1.2*hold,0,0)}
for name,func in [('idle',idle),('flex',flex),('hurt',hurt),('attack_aqua',attack)]:
 poses=[make_pose(i*2 if name=='idle' else i,func(i)) for i in range(115)]
 d={'frames':228 if name=='idle' else 114,'fps':30,'loop':name=='idle','interpolation':'linear','poses':poses}
 if name=='attack_aqua':d.update({'label':'Tidehook Thrust','gene':'Aqua','delivery':'melee','impact':45,'release':33,'recover':55,'travel_start':25,'trail_start':34,'trail_end':46,'socket':'spear_arm','tip':[365,85],'equipment':'harpoon','vfx_style':'tideglass_thrust'})
 dump(root/'Animations'/(name+'.json'),d)
print('Generated 7 placed assets, 4 distinct procedural performances with 115 sampled poses each. No Godot run.')
