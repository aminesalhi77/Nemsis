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

## Dedicated native redesign — unmerged, awaiting PC review
The current batch replaces this attack's old generic visuals with a separate
`GraveboundTremorVFX.gd`, C phase sampler/C++ binding and
`GraveboundTombstoneTremor.gdshader`. Ground sigils, a traveling fissure,
individual rising grave markers with markings, low mist and ghostly flecks
use the existing home and defender-ground anchors. These are not sampled from
the claw; floor alignment remains unverified. The old controller, composer and
impact mapping are retained in `Backups/GraveboundTremor_PreNative/`; other
attacks including the approved Gravebound Umbra replacement are untouched.
Release 18 and one gameplay contact at 30 are unchanged. VFX never deal damage.

Native debug/release builds, eager load, C phase/linkage tests, static GDScript
parsing and shader interface checks passed without running Godot. Shader
compilation, actual appearance, 1440p quality, both facings, floor alignment,
effects toggle, cancellation and performance remain unverified. One bounded
shader pass and a lighter mobile detail path do not guarantee speed or phone
compatibility. Rebuild the native extension and restart Godot before testing;
back up saves and review Gravebound Studio's TERRA attack on PC.
