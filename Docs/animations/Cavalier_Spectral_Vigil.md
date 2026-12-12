# Dread Cavalier — Spectral Vigil idle

## Identity and reference
A skeletal armored rider watches from a spectral horse; violet flame surrounds
its mane and scythe. The MGG Animator skill was reread. Inspected viewer source
illustrates coordinated nested transforms and separate time-based effects, but
no comparable mounted idle playback was observed. This performance and
procedural effects are original. No MGG or MyCreativeFX assets were used;
MyCreativeFX game redistribution terms remain unverified.

## Motion and rig
`Animations/idle.json` loops over 144 frames at 24 fps. The mount's neck and
head scan slowly; the rider's head, mane, tail and cloak follow with offset
phases. Root, horse body, legs, rider torso, arms, hands and scythe have no
animated tracks: the rider/scythe still follow their parent hierarchy. The
source art has a raised foreleg, not four planted hooves. The six-second loop
matches at its endpoints; normal auto-flex can interrupt it before completion.

This is still a cutout rig, not a guaranteed continuous surface. A rest-pose
alpha audit found zero parent-child overlap within 30 pixels of the configured
pivots for rider/horse, rider head, both rider shoulders, left hand/scythe,
horse neck/head and two leg joints. Pivots can lie away from the actual seam;
this does not prove a visible gap or prove continuity. Existing seam patches and
under-support remain, but no artwork or pivot repair was performed. Restrained
motion reduces risk, not eliminates it. Inspect shoulders, grip, neck, rider seat,
legs, cloak and both facings in motion; correct art/rig if they disconnect.

## VFX and verification
Existing violet eye, mane and scythe ambience is preserved. A new idle-only
six-second violet haze, broken low arcs and motes draw behind the mount, sampled
by the idle clock; their placement relative to the actual floor is unverified.
They do no gameplay damage. Other clips and inherited shared ash defeat remain
unchanged. Static tests check split registration, pose/loop, original clip
preservation, effect scope and alpha reconstruction; none prove rendered
continuity, grounding, effect placement or runtime behavior. No Godot, headless
engine or screenshots were run. PC review should include idle/flex/attacks/hurt
transitions, shared defeat, revival, eye/weapon effects and grounding.
