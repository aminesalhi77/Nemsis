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
Existing ground cracks, dust, rocks, faultline and target impact remain. New crown outlines and flecks erupt together on the single contact frame (frame 30), along the whole wave line, scoped to Skeleton King and `king_crownfall_rupture` clip style; they are cosmetic. See the revision below. Home and defender ground anchors, staff-to-floor distance and
the apparent floor plane are not visually verified. The wave is not emitted
from the staff tip.

Static checks cover separation, preserved clips, scope, wave timing, hierarchy,
ground-wave and single-contact contracts, not runtime or visuals. No Godot,
headless engine or screenshots were run. PC review must include both facings,
wave direction/timing, floor and effect placement, seams, HUD/zoom, damage,
interruption, return to idle, shared ash defeat and revival.

## Revision: the crown eruption finishes at once

Reason: the crowns used to appear one by one as the wave reached each segment.
On PC that read as a sequence of pop-ins, not one rupture. The wave itself is
the travelling part; the crown eruption is the finish, and it should be a single
event.

Plan (same method as the Sovereign Drive revisions: state the reason, change one
contract at a time, keep everything else fixed):
- Every crown shares one age measured from the contact frame, so all twelve rise
  on the same frame and fade on the same window.
- Crowns differ in stature by a fixed hash (0.85 to 1.15). Their timing does not
  differ, so the eruption reads as one event.
- Flecks launch from the crown tops on the same clock as the crowns.
- Unchanged: the travelling wave, cracks, rocks, dust, faultline, the target
  impact and the contact frame. The release and contact timing are not moved.

Result: `_king_crownfall` in `Scripts/Mutants/AttackVFXComposer.gd` is one loop
over a single contact-based age. Static checks: the file parses with `gdparse`.
Not verified: nothing was run in Godot. PC review: the crowns should appear
together at frame 30, with no crown visible before the contact frame. Check
both facings and that the eruption does not overlap the Sovereign Drive or
the Royal Eclipse.
