# Gravebound — Tombstone Tremor (Terra)

## Intent and reference
Gravebound braces beneath its shoulder stone and sends a sequence of grave
markers erupting toward the defender. The creature stays at home; the ground
wave travels. The MGG animation skill was reread. Inspected viewer source
illustrates nested poses, transport and timed effects, but comparable
Gravebound ground-wave playback was not observed. Motion and procedural
VFX are original. No MGG or MyCreativeFX assets were used; MyCreativeFX game
redistribution terms remain unverified.

## Motion and integration
The dedicated `Animations/attack_terra.json` is 60 frames at 24 fps. Frames
0–17 gather; release is 18; the wave reaches the defender ground point and the
director emits one contact at 30; sustain ends at 34; remaining frames settle.
Root, torso, legs and shoulders remain fixed locally; the stone-side arm carries
its claw, and the gravestone stays attached to the shoulder without independent
rotation. Head and tail follow. The wave begins at the actor's home anchor,
not a sampled claw or gravestone contact; no physical strike is claimed. Other
clips, legacy fallback, HUD/camera and inherited shared ash defeat are unchanged.

A prior local alpha audit found no direct parent-child overlap near the head,
shoulder, slab, arm and claw pivots. Pivots may be offset from actual seams and
seam overlays were not measured; this neither proves gaps nor continuity. No
art or rig repair was made. Review both facings, neck, shoulder, slab, arm,
claw, hips, tail base and floor alignment on PC; repair if needed.

## Effects and testing
Existing ground cracks, faultline, dust, rocks and target impact remain. New
tombstone-shaped outlines and flecks appear sequentially along the wave as its
segments arrive. They require Gravebound identity and `grave_tombstone_tremor`
clip style and are cosmetic. The home and defender ground anchors and apparent
floor plane are not visually verified. The wave is not emitted from the claw.

Static checks cover separation, preserved clips, scoped timed effects,
hierarchy and ground-wave/single-contact contracts, not engine behavior or
visual quality. No Godot, headless engine or screenshots were run. PC review
must include both facings, wave direction/timing, floor placement, seams,
HUD/zoom, damage timing, interruption, return to idle, shared defeat and revival.
