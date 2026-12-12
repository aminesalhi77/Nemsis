# Abyssal Diver — Pressure Shock (hurt)

## Intent and reference
The heavy pressure suit absorbs a hit with a helmet jolt and delayed arm recoil,
then settles without collapsing. The MGG animation skill was reread. Inspected
viewer source illustrates separate timed clips and nested poses, but comparable
diver hurt playback was not observed. Motion and procedural effects are
original. No MGG or MyCreativeFX assets were used; MyCreativeFX redistribution
terms remain unverified.

## Motion and rig
The dedicated `Animations/hurt.json` is 22 frames at 24 fps, non-looping.
Frames 0–4 recoil, 4–11 follow through and counter, and 11–22 settle. Root,
torso, legs and shoulders remain at rest locally; each claw follows its parent
arm. Head and arms rotate at most five degrees. Idle, personality, attacks,
legacy fallback and inherited shared ash defeat remain unchanged.

The prior local alpha audit found no direct parent-child overlap within 30
pixels of the head, shoulder, arm and claw pivots. Pivots can lie away from
seams and seam overlays were not measured; this neither proves gaps nor
continuity. Small rotations do not repair artwork; no art or rig repair was
made. Check helmet, neck, shoulders, elbows, claws, hips and boots in both
facings on PC; repair as needed.

## Effects and testing
Existing hurt sparks and bubbles remain. A brief aqua pressure ripple is drawn
behind the suit only during hurt, using an estimated master-size center rather
than the actual hit point; it may be obscured. It is cosmetic and does not
apply damage. Rapid successive hits may not restart the hurt state and need
PC testing.

Static checks cover registration, preserved clips, state scope, timing,
hierarchy and shared defeat, not runtime or visual quality. No Godot, headless
engine or screenshots were run. PC review should include both facings, effect
placement, joints, repeated hits, interruption, return to idle, shared ash
defeat and revival.
