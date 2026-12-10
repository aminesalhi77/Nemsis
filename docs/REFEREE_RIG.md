# Skeletal referee — first implementation milestone

## What is actually implemented

A standalone Godot **Skeleton2D + Bone2D + weighted Polygon2D + AnimationPlayer**
referee, using the user's latest approved `refree.png` design. It is not a sprite
sheet, offline pose packet, combat mutant or replacement portrait.

- Reusable actor: `Scenes/Characters/Referee.tscn`.
- F6 review: **`Scenes/Dev/RefereeStudio.tscn`**.
- Runtime: `Scripts/Presentation/RefereeRig.gd`.
- Review controls: `Scripts/Presentation/RefereeStudio.gd`.
- Assets/data: `Assets/Characters/Referee/`.
- Approved original: `references/referee-approved-separated-master.png`, unchanged.

**This actor is NOT connected to the live combat scene yet.** The existing sheet
referee and the current arena remain in place. The continuous-hall scene/HUD,
battle-reactive referee clips and stronger mutant base idles are later stages.
PR38 remains a draft for review. At the user’s request, the published branch also
includes the existing arena/layout and squad presentation edits and reference art.
The selected hall painting is a reference asset, not integrated into live combat. No combat, ownership or save code changed.

## Review in graphical Godot

Pull branch `arena/6b31899f-nemsis` (PR38), open the project in the normal graphical
Godot editor and allow imports to finish. Open `Scenes/Dev/RefereeStudio.tscn`,
then press F6 (Run Current Scene), not F5 (the live game still uses the old referee).
No owned mutants or battle setup are required.

Controls:

- Large animated rig and synchronized **110px visible-height** arena-size view.
- Pause/resume, single step1/24s, restart idle, speed0.5x/1x/2x.
- BIND POSE to compare the assembled neutral artwork.
- BONES / BOOT CONTACTS to see hierarchy and sole contact markers.
- 110px MAIN VIEW to check whether idle reads at the proposed battle scale.
- LIGHT BACKGROUND to inspect dark outlines and possible alpha seams.
- Four-second scrub slider; scrubbing pauses playback.

Review the free-hand gesture, head/chest movement, coat follow-through, microphone
alignment, boot/deck contact and alpha boundaries. Check at full view AND110px.
Do not approve only by seeing a cutout image or reading the passing test count.

## Asset preparation / rig design

The source PNG already has real transparency. The magenta fringe was removed in a
derived RGBA image without black-keying or erasing the dark coat. Add16px transparent
padding. The original source hash is pinned by the offline guard.

Three runtime layers exactly partition the cleaned master at bind:

1. Deck/hull.
2. Rider, including boots and split coat tails.
3. Existing painted thruster light, independently pulsed (no new VFX silhouette).

The rider is a continuous weighted skin rather than a stack of narrow rigid elbow
and coat cutouts. This avoids exposing unpainted joints within the **idle's tested
motion envelope**. It does not invent hidden anatomy or provide unlimited poses.
No new generated image was needed for this milestone.

Fourteen bones including root: deck, pelvis, chest, head, two three-bone arm chains
(with mic hand), three coat panels. The microphone remains in the mic-hand skin.
Jaw/fingers are not separately animated; the approved painted expression remains.
A future mouth/jaw performance needs appropriate mouth/underpaint support, not a
rotated sliced mouth or an invented animation claim.

Both sole zones and their neighboring mesh vertices are100% deck-bound. The upper
rider counterbalances the deck roll. There is no solver/physics/combatant involved.
A small amount of deck paint inside the boot ownership masks is intentionally
also deck-weighted, preserving the approved occlusion without hallucinating the
hidden deck. No separate floating torso or disconnected platform is introduced.

The body mesh has2028 vertices /1830 occupied triangles; deck392/432; thruster75/54.
Weights are normalized with at most four influences per vertex, matching Godot's
native2D skinning limit. Transparent border vertices inherit the nearest visible
anatomy's weights. This fixes finger-border foldovers exposed by stronger hand
motion. Smooth joint weight transitions prevent wrist-cell inversion.

## Authored watch idle

Four-second looping AnimationPlayer clip at24fps, with sampled periodic curves
converted to dense linear keys and clamped to the authored envelope:

- root hover travel, small independent deck roll;
- pelvis counterbalance, chest breathing and head scanning;
- restrained mic-hand adjustments;
- visibly gesturing free upper arm/forearm/hand;
- separate left/center/right coat follow-through;
- restrained existing-thruster alpha pulse on the same clock.

It is not a whole-picture bob. Pause, playback speed, scrubbing and restart share
one manually advanced animation clock. The large and small review actors are
synchronized; bind view disables the animated thruster pulse as well.

The first runtime test caught same-animation restart failing to reset playback;
`play_idle` / bind switching explicitly stop and restart the player now.

## Rebuild / validate

Python tools need Pillow, numpy and scipy:

```sh
python Scripts/tools/build_referee_rig.py
python Scripts/tools/check_referee_rig.py
godot --headless --path . --editor --import
godot --headless --path . --script Scripts/tests/test_referee_rig.gd
```

The guard verifies unchanged approved source, no opaque magenta fringe, transparent
padding, exact bind RGBA reassembly, normalized weights, valid triangles, sole
weights and no gameplay/save/old-sheet calls in the new actor/review code.

Godot4.5.1 headless: **32 new assertions PASS**. They instantiate the actual actor
and studio, verify native skeleton/skin paths, bind equivalence under transformed
placement, independent motion, sole contact, microphone proximity, seamless loop,
clock speed/pause/restart, thruster pulse and actual110px review sizing. Across65
sample times all occupied CPU-probed skin triangles remain finite/non-folded and
sole vertices remain deck locked. CPU probes test transforms; they are not rendered
frames and do not verify GPU filtering, shaded seams or visual appeal.

All seven existing Godot suites also pass: **497 total assertions** including the
new suite. Main startup smoke and five offline scope/asset guards pass. Twenty-three
protected rules/save/catalog/rig/attack/VFX files remain byte-identical to the
approved combat baseline. Scope guards cover the authorized presentation edits and referee asset directory;
existing attack/VFX/rules preservation checks are retained.

The historical VFX-only `check_vfx_scope.py` is not applicable to this combined
presentation branch: it fails against its older `122ae24` baseline on the already
approved Sovereign motion changes. It was not weakened; current preservation is
checked by `check_playable_scope.py` and `check_attack_scope.py`.

The reduced engine still has existing dummy-physics/UID path-fallback warnings;
verbose referee-suite shutdown reports autoload audio resources, not referee rig
objects. The gene-picker's old three-resources shutdown error remains the previously
baseline-reproduced issue. No SCRIPT ERROR or runtime geometry ERROR was observed.

**No graphical signoff is claimed:** the available engine has no graphics backend.
The next gate is review of this actual F6 scene in graphical Godot. No new concept
or source PNG should be presented as a screenshot of animated engine output.

## Remaining stages

After the idle is approved: intro / side-indication / heavy-impact / result clips;
read-only battle adapter synchronized with visual contact and defeat settlement;
new hall + larger normal teams + non-obscuring HUD; stronger Cheester/Sovereign base
idles. Preserve normal selected-team routing and all approved attack/defeat rules.
When exporting, include the JSON rig/motion files and all referenced runtime PNGs;
no export preset currently exists in this project.
