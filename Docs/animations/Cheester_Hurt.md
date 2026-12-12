# Cheester: armored hit reaction (revised)

## Intent and reference limits

Cheester is a heavy, wide armored cheese mutant with a cyan chest reactor and
oversized gauntlets. His hit reaction should read as a force moving *through*
that mass, not a single image shaking. MGG Animator's public viewer architecture
supports separate timed, nested parts and layered effects. We have inspected the
code, **not watched a particular MGG clip**; this motion and these effects are
original and the timings below are design decisions, not copied measurements.

## Rig facts inspected

Cheester uses a shared `MutantRig` implementation but individual rig and
animation data. His torso and hip are root children; head, both shoulders and
cape are torso children; arms and fists follow nested shoulder/upper-arm/forearm
chains. Runtime art uses the existing padded `Overlap` pieces, with calibrated
joint overrides. Both legs and root stay at their rest transforms in this clip.
This avoids adding a whole-body skid or independently translating a wrist.

A static alpha check found overlapping parent/child pixels close to the neck,
shoulders, upper arms, forearms, fists and cape at the **rest pose**. This is not
a test of every interpolated pose and cannot rule out gaps, odd overlaps or art
penetration. No cutouts, pivots or other clips were changed for this revision.

## Timing and motion: 18 frames at 24 fps (0.75 seconds)

| Frames | Intent | Body | Secondary movement |
| --- | --- | --- | --- |
| 0–2 | Contact | Chest starts a short backward/downward recoil; feet stay fixed. | Head and arms initially lag; cape starts moving later. |
| 2–4 | Absorb | Torso reaches its maximum displacement and rotation. | Shoulders follow; head begins catching up and gauntlets swing. |
| 4–6 | Follow-through | Torso begins returning. | Head and forearms reach their stronger recoil after the torso; cape peaks last. |
| 6–9 | Recover | Chest travels toward its neutral position. | Limbs and cape continue to lag rather than reversing together. |
| 9–12 | Counterbalance | Torso passes slightly forward. | Head follows; cape swings in the opposite direction. |
| 12–18 | Settle | Body returns to bind pose. | Fists and cape settle last; animation then blends to idle. |

Values are in `Assets/Mutants/Cheester/Animations/hurt.json`; linear segments and
explicit poses keep the timeline predictable. Negative horizontal movement is
local to the rig, so mirroring the rig also mirrors the reaction. The reactor
accent samples the same elapsed hurt time: short flicker/dip, partial cyan arc
and staggered sparks. It is cosmetic, stays near the chest and disappears when
hurt is interrupted or complete. It creates no damage or turn events.

## Integration and known limits

The combat visual controller starts `hurt` at contact for a living defender.
An interruption changes rig state and clears the cosmetic effect; defeat follows
its existing path. Combat may reset living actors to idle at the end of the
attack presentation, so unusually short enemy attacks could cut the tail of the
reaction short. The 0.75-second timing and blend need real gameplay review.

Static tests check the file registration, frame order, planted leg tracks,
rest-pose overlap near selected joints, effect state/timing structure and that
other animations are unchanged. They do **not** certify Godot import, actual
interpolation, attachment visibility, feel, mirrored rendering or VFX quality.
No Godot or screenshots were run. On PC inspect: both facings; neck/shoulder/
elbow/wrist seams throughout; foot contact; interruption by attack and defeat;
impact timing; reactor placement; and reaction legibility at battle scale.
