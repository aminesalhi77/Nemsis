# Skeleton King — Crownfall Rupture (Terra)

## Intent and reference
The armored skeletal monarch commands a sequence of crown-shaped eruptions
along a ground wave. He remains at home instead of chasing the target. The MGG
animation skill was reread. The inspected viewer source illustrates nested
transforms, attack transport and timed effects; comparable king ground-wave
playback was not observed. Motion and procedural effects are original. No MGG
or MyCreativeFX assets were used; MyCreativeFX redistribution terms remain
unverified.

## Motion and combat integration
The dedicated `Animations/attack_terra.json` is 60 frames at 24 fps. Frames
0–17 gather; release is frame 18; the wave reaches the defender ground point
and the director emits a single contact at frame 30; 30–60 settle. Root, torso
and legs stay at rest locally. The staff-side arm rotates slightly and carries
its child hand and staff; the staff has no independent rotation. Head, crown and
cape follow. The wave starts at the actor's home presentation anchor, not at a
sampled staff-to-floor contact; no physical strike is claimed. The ranged
attack, melee attack, legacy fallback, idle, flex, hurt, HUD/camera and shared
ash defeat are unchanged.

The staff grip, head, arm and cape are cutouts. A previous local alpha audit
found no direct parent-child overlap near several pivots. These may be away from
the actual seams and overlays were not measured: this neither proves gaps nor
continuity. Restrained rotation cannot repair artwork. Review both facings,
shoulder, elbow, grip, staff, crown, cape and hip on PC; repair if required.

## Effects and testing
Existing ground cracks, dust, rocks, faultline and target impact remain. Crownfall Rupture is one rebuilt attack on one clock (see the rebuild section below): a single front travels from home to the target, and every crown, rock, dust cloud, ring and flash of the eruption starts from the contact frame (frame 30). The old per-segment wave, faultline and crownfall code was removed for this clip. Home and defender ground anchors, staff-to-floor distance and
the apparent floor plane are not visually verified. The wave is not emitted
from the staff tip.

Static checks cover separation, preserved clips, scope, wave timing, hierarchy,
ground-wave and single-contact contracts, not runtime or visuals. No Godot,
headless engine or screenshots were run. PC review must include both facings,
wave direction/timing, floor and effect placement, seams, HUD/zoom, damage,
interruption, return to idle, shared ash defeat and revival.

## Rebuild: Crownfall Rupture as one finished attack

Reason: the earlier build placed its wave, crowns and ground pieces one segment
at a time, so the attack read as parts arriving in turn on PC. The user asked
for the attack rebuilt at once rather than patched, with the reason and plan
written down, and the old version removed.

Plan:
- A single front travels from the home anchor to the target between the release
  (frame 18) and contact (frame 30). It is one continuous ridge with a dark
  groove and a bright lip, not segments.
- At contact, one age drives the whole eruption: one crest polyline with twelve
  crowns (stature varies by a fixed hash, timing does not), twelve crown flecks,
  sixteen rocks and ten dust clouds along the path, plus the impact flash, five
  shock rings and eight rocks at the target. Everything ends on the same window.
- Removed: the per-segment `_ground_wave` for this clip, the king's faultline and
  crownfall calls, and the king's separate Terra impact. `_king_faultline` stays
  for Dread Cavalier, and `_king_impact` stays for the other king attacks.
- Unchanged: the motion clip, timing (release 18, contact 30), the defender's
  target point, and every other Skeleton King or Terra attack.

Result: `_king_crownfall_rupture`, `_crownfall_front` and `_crownfall_eruption`
in `Scripts/Mutants/AttackVFXComposer.gd`. `gdparse` passes on the file.

Not verified: nothing was run in Godot. This pass is GDScript only; it has no
native sampler and no new automated test. PC review: the front should move
smoothly from home to the target with no pieces; no crown should exist before
frame 30; everything should erupt together; both facings; no overlap with the
Sovereign Drive or the Royal Eclipse.
