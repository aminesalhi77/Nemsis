# Crystalline Sovereign — armored recoil

## Intent and reference
The existing armored sword-bearing dragon absorbs a hit through his chest and
head while remaining planted. His sword and tail lag the torso; a restrained
violet crystal flash supports the impact. This is original work inspired by the
MGG Animator source's separate nested transforms and timed effects, not a copy
of a specific animation. No comparable MGG dragon hurt was watched. No external
assets were used; MyCreativeFX redistribution terms remain unverified.

## Rig and timing
The separate `Animations/hurt.json` is 18 frames at 24 fps (0.75 seconds).
Frames 0–3 recoil through torso, 3–7 let head, sword arm and tail follow,
7–12 counterbalance, and 12–18 settle back to rest. Missing channels at any
pose resolve to rest, so lag is explicitly authored. Torso moves up to 10 master
pixels backward in native-left coordinates; mirroring flips the response. Root,
hip and legs remain at rest; the sword has no independent channel and follows
its hand → forearm → upper arm → shoulder → torso hierarchy.

The torso and hip are independent root children. The existing alpha audit flags
shoulder, grip and tail pivots; the waist may open or overlap as the torso moves.
Smaller bounded transforms do not repair the rig or prove continuity. The effect
is anchored to master point [411, 355] relative to the torso joint and follows
the animated torso; its actual position and layering are unverified. Inspect
waist, neck, shoulders, sword grip and tail throughout both facings on PC, and
repair rig/art if the cutouts separate or intersect.

## Effects and integration
`SovereignHurtCrystals.gd` samples the hurt clock, drawing a brief violet-white
flash and seven small crystal splinters around the torso. It is visual-only,
clears on other states, and adds no health/damage logic. Combat selects hurt for
living defenders and shared ash defeat for killing blows. Existing 0.08-second
entry/0.12-second idle blending and same-state no-restart behavior remain; combat
may interrupt the tail of the reaction when an attack presentation finishes.
Review rapid hits, interruptions, blend, defeat/revival and VFX in actual battle.

Static checks validate the resource, phase keys, planted tracks, sword parenting,
scoped effect and unaffected non-hurt clips. They cannot certify engine loading,
motion, joint continuity, placement, blend or visual quality. No Godot, headless
engine or screenshots were used. PC visual review is required.
