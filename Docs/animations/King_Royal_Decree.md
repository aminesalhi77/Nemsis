# Skeleton King — Royal Decree (personality)

## Intent and reference
The skeletal monarch slowly gestures with his free hand and surveys the arena,
then settles back into his vigil. This is the random personality action, not an
attack. The MGG animation skill was reread. The inspected viewer source shows
nested poses and independent timed effects, but no comparable king personality
playback was observed. Motion and procedural effects are original. No MGG or
MyCreativeFX assets were used; MyCreativeFX game redistribution terms remain
unverified.

## Motion and rig
The dedicated `Animations/flex.json` is 120 frames at 24 fps, non-looping, and
retains `personality: true`. Frames 0–30 prepare the head and free-arm gesture;
30–70 hold the decree as the cape follows; 70–120 counter and settle. Root,
torso, legs, shoulders, staff-side arm, hands and staff stay at rest locally.
The crown follows the head, and the free hand follows its parent arm. The
existing random idle-to-flex selection is unchanged; neither this clip nor its
effects deal damage. Idle, attacks, hurt, legacy fallback and inherited shared
ash defeat are unchanged.

The rig uses separate painted parts and seam overlays. The prior rest-pose
alpha audit found no direct parent-child overlap within 30 pixels of multiple
pivots including head, crown, shoulders, elbows, hands and staff. Pivots can
lie away from the seam and overlays were not included, so this neither proves
a visible gap nor continuity. No art repair was made. Check both facings,
head/crown, free elbow/wrist, shoulders, staff grip, hip and cape on PC; repair
art/rig if needed. The small arm rotation may not read clearly at combat size.

## Effects and limitations
Existing eye, staff and head-wisp ambience remains. A violet broken circular
crest appears behind the character during flex, sampled on the animation clock
and faded before the action ends. Its center is estimated from master size,
not a bone socket, and may be occluded. It is cosmetic and has no game effect.

Static checks cover clip separation, timing, parent chain, state scope, other
clips and shared defeat. They do not establish runtime, joints, visual placement
or animation quality. No Godot, headless engine or screenshots were run. PC
review must include both facings, gesture readability, seams, crest placement,
auto-flex and return to idle, shared defeat and revival.
