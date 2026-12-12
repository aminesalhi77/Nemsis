# Wolfskin Warden — Trophy Roar personality action

## Intent and reference
The existing human warrior, wearing a wolf pelt, draws breath and lifts his chin
in a defiant roar-like challenge, then returns to guard. This is a random idle
personality action, not an attack or muscle flex; no roar audio is added. The
MGG Animator skill was reread. Inspected source informed nested transforms and
independent timed effects; no comparable MGG warrior animation was observed in
playback. The poses and procedural visuals are original. No third-party assets
were used; MyCreativeFX redistribution terms remain unverified.

## Rig and timing
The split `Animations/flex.json` lasts 72 frames at 24 fps. Frames 0–16 gather,
16–24 lift the head and torso, 24–34 hold the challenge, and 34–72 return with
pelt/hair follow-through. Root, hip, legs, boots, wolf cowl and sword have no
independent tracks. The cowl follows head → torso and the sword follows hand →
forearm → upper arm → torso. The cowl therefore stays hierarchically attached,
but this is not proof of visually connected cutout seams.

Prior rest-pose pixel checks found no parent/child overlap near several pivots,
including neck, cowl, pelt, sword grip and right arm; pivots can be displaced
from actual seams. The separate hip and torso also make the waist vulnerable.
This clip limits head, pelt and arm rotations but deliberately moves them: gaps
or intersections are still possible. No rig or art repair was made. On PC
review the neck, cowl, waist, sword grip and pelt in both facings throughout
motion, and repair artwork/rig if disconnected. Also judge whether the pose is
expressive enough; numerical amplitudes alone cannot establish performance.

## Effects and verification
`WardenFlexSpirit.gd` samples the flex clock and draws three wide, broken earth
rings, two pale spirit arcs and twelve rising motes behind the fighter. It fades
before recovery ends and hides on other states, without timers or gameplay.
The static guard verifies the separate clip, key phases, hierarchy, bounded
channels, idle preservation, identity-scoped effect and unaffected attacks/hurt.
It does not execute Godot or validate animation, effect placement, interruptions,
visual continuity or runtime exports. No engine, headless run or screenshots
were used. On PC check flex selection, readability, aura, recovery, interruption
by attacks/hurt/defeat and revival.
