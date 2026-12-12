# Crow Reactor — Chase the Spark personality variant

## Intent and reference
Crow Reactor, the existing crow-headed mechanic with a green reactor pack,
tracks a loose spark as it darts past his mask and claws and then returns to the
pack. This is an idle personality action, not an attack. The MGG Animator skill
was reread: inspected source informed separately timed nested motion and effects,
but no comparable crow spark animation was observed. The performance and
procedural VFX are original. No third-party assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and selection
`Animations/flex_spark.json` is 192 frames / 24 fps and shares the main flex's
eight-second duration. Frames 0–36 notice and track the spark from the pack to
the mask; 36–92 follow it between the two claw regions; 92–125 track its return
toward the mask; 125–163 follow it back to the pack; 163–192 settle. The existing
absolute-time spark path and mapped anchors are preserved. Head, torso, pack,
arm/forearm and claw tracks change with staggered poses; root and legs stay at
rest. `flex` still lists `["flex", "flex_spark"]` as eligible variants, and the
main capsule flex remains unchanged.

The body is still a single continuous UV-warped image driven by control tracks.
Claws do not physically articulate, and a static round-trip or fold check cannot
prove a convincing chase, spark placement, leg grounding or visual continuity.
The surface was previously called better, not fully approved. Review both facings
and all spark/claw interactions on PC; fix the rig/effects if they look detached,
penetrate or do not read as a chase.

## VFX and verification
The existing green spark, glowing trail, orange motes and event rings remain;
three rotating green electrical arcs now surround the spark only in its own
variant draw path. Effects are sampled from the same clock and have no damage or
gameplay behavior. Static checks cover split registration, selection, timings,
main capsule flex preservation, scoped effect and sampled surface deformation.
They cannot establish engine runtime, visual quality, exports, interruptions or
prop alignment. No Godot, headless engine or screenshots were used. On PC test
variant selection, both facings, interruptions, shared defeat and revival.
