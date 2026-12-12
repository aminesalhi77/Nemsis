# Crow Reactor — Blackout Flock (Umbra)

## Design and reference
Crow Reactor is the existing crow-headed mechanic and green reactor carrier.
This ranged Umbra attack gathers shadow at his claw and sends a flock of
procedural dark birds across the arena. The MGG Animator skill was reread;
inspected viewer source illustrates coordinated nested poses and timed effects,
but no comparable attack playback was observed. Motion and VFX are original;
no unlicensed MGG or MyCreativeFX assets are incorporated (MyCreativeFX game
redistribution terms remain unverified).

## Motion, timing, and rig
The separate `Animations/attack_umbra.json` is 96 frames at 24 fps. Frames
0–28 brace and gather shadow; frame 29 releases the flock; frame 48 is the
single director contact; frame 50 ends sustain; frames 50–96 recoil and settle.
The right claw is the existing mapped launch socket. Head, torso, pack and arms
have staggered deformations; root and leg tracks stay at rest. Ranged delivery
keeps the actor at home, and the existing HUD, camera and damage pipeline are
unchanged. Other attacks, personalities and shared defeat remain unchanged.

The visible image is one continuous UV-warped surface, not independently
articulated body parts. Static warp and mapper sampling cannot establish a
connected silhouette, planted feet, convincing windup, socket placement or
both-facing visual quality. The earlier surface was called better, not fully
approved. Review these in the PC build, including interruption, impact/damage,
HUD restoration, camera, effect layering and return to idle.

## VFX and limitations
Existing identity-scoped violet-black charge smoke, bird silhouettes, trails
and target burst remain. Twelve additional procedural feather-like diamonds
spiral outward around the target impact, sampled from the attack clock. The
ranged target is a torso-height aim point, not the defender's feet: this is a
target effect, **not a true arena-floor effect**. A grounded arena effect
requires a defender-feet anchor and remains unfinished. Static checks validate
clip registration, preserved other clips, timing, routing and sampled warp;
no Godot runtime, headless engine or screenshots were used.
