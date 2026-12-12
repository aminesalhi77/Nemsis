# Wolfskin Warden — watchful guard idle

## Identity and reference
Wolfskin Warden is the existing human warrior wearing a wolf cowl and pelt, not
a new wolf creature. The intended idle is an alert, grounded guard: slow chest
rise, watchful head counter-turn, delayed pelt and sword-arm settling. Inspected
MGG Animator source informed nested transforms and separate timed effects; no
comparable wolf-pelt warrior idle was observed in playback. This original work
uses no third-party assets. MyCreativeFX redistribution terms remain unverified.

## Rig and timing
The rig has 21 parts: hip and torso are root children; head, pelt and arms are
children of the torso; cowl and hair follow the head; sword follows hand →
forearm → upper arm → torso. Existing dark joint supports are unchanged. The
separate `Animations/idle.json` loops at 96 frames / 16 fps. Frames 0–24 inhale,
24–48 settle and counter-turn, 48–72 shift back, 72–96 return to rest. Root,
hip, legs, boots and sword have no animated tracks. Most movement is a small
common torso transform, with deliberately limited independent head, pelt, hair
and sword-arm rotations. This protects potentially weak cutouts but may read too
subtle; PC review should decide whether artwork/rig needs repair before making
the motion more expressive.

The rest-pose pixel audit found no parent/child alpha overlap within 30 pixels
of several pivots, including neck, cowl, pelt, sword grip and right arm. A pivot
may be offset from a visible seam, so this is a warning rather than conclusive
proof of a gap. It is also not proof of connection during interpolation. Torso
and hip are independent root children; inspect their waist seam too. No rig or
art repair was made. In PC playback inspect both facings, all seams, foot
placement, motion readability and whether the wolf cowl stays on the head.

## Effects and checks
`WardenIdleMist.gd` samples the same six-second idle clock, drawing three broad
broken earthy floor rings and ten drifting pale flecks behind the character.
It appears only in idle; interruption hides it. It does not change gameplay.
Its placement and apparent size have not been rendered or reviewed. Static tests
check the separate clip, scoped effect, planted leg tracks, preserved non-idle
clips and joint overlap warnings. They do not test Godot runtime, exports,
interruption, visual continuity or quality. No engine, headless execution or
screenshots were used; user PC review remains necessary.
