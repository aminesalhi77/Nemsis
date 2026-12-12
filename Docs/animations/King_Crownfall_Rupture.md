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
Existing ground cracks, dust, rocks, faultline and target impact remain. New
crown outlines and flecks appear sequentially along the wave as each segment
arrives, scoped to Skeleton King and `king_crownfall_rupture` clip style; they
are cosmetic. Home and defender ground anchors, staff-to-floor distance and
the apparent floor plane are not visually verified. The wave is not emitted
from the staff tip.

Static checks cover separation, preserved clips, scope, wave timing, hierarchy,
ground-wave and single-contact contracts, not runtime or visuals. No Godot,
headless engine or screenshots were run. PC review must include both facings,
wave direction/timing, floor and effect placement, seams, HUD/zoom, damage,
interruption, return to idle, shared ash defeat and revival.
