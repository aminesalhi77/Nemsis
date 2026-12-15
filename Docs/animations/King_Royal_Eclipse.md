# Skeleton King — Royal Eclipse (Umbra)

## Intent and reference
The armored monarch casts a violet eclipse from his staff without advancing;
his free arm commands while his head and cape follow. The MGG animation skill
was reread. Viewer source illustrates nested transforms, transport and separate
timed effects, but no comparable king attack playback was observed. Motion and
procedural effects are original. No MGG or MyCreativeFX assets were used;
MyCreativeFX game redistribution terms remain unverified.

## Motion and integration
The dedicated `Animations/attack_umbra.json` runs 60 frames at 24 fps. Frames
0–17 prepare, release is 18, contact is 30, sustain ends at 34, and the
remaining frames settle. Existing ranged movement stays at home and the director
emits one contact. Root, torso, legs, staff-side arm, hand and staff remain at
rest locally; the crown follows the head and the free hand follows the arm.
Other clips, the inline legacy Umbra fallback, camera/HUD and shared ash defeat
remain unchanged.

The staff-tip socket `[-55,-230]` is an estimate; the stream samples its
current position during follow-through. The actor feet anchor is not a verified
floor point, and ranged target is torso-height, not defender ground. The prior
local alpha audit found no direct parent-child overlap near several head,
shoulder, arm, hand, staff and cape pivots. Pivots may be offset from the seam
and seam overlays were not measured; this neither proves separation nor
continuity. Small rotations do not repair artwork. Review both facings, grip,
neck, free arm, crown, cape, staff tip and floor placement on PC.

## Effects and testing
Existing king charge, eclipse stream and target impact remain. A broken violet
seal expands at the attacker feet anchor at release, while curved fragments
follow the stream's advancing endpoint. New effects require both Skeleton King
identity and this clip's `king_royal_eclipse` style, leaving the fallback
unchanged. They are cosmetic and do not deal damage.

Static checks cover separation, prior clips, scope, timings, parentage and
ranged/contact contracts, not engine behavior or visuals. No Godot, headless
engine or screenshots were run. PC review must include both facings, spell
alignment and direction, floor, damage timing, HUD/zoom, interruptions, return to
idle, shared ash defeat and revival.

## PL1 — dedicated native Royal Eclipse, awaiting PC review
Approved plan PL1 replaces the generic king layers for this exact attack only
(`SkeletonKing` + `attack_umbra`). Layers: a cracked violet seal at the feet
anchor, a staff-origin stream that deforms along a curved, travelling wave to the
torso target, cracked shards riding the front and scattering at contact, motes
that charge, travel and float away, and a corona/contact bloom with a dark
occluding disc. `KingRoyalEclipseVFX.gd`, the C sampler `king_royal_eclipse.c`,
its C++ binding and `KingRoyalEclipse.gdshader` are dedicated to this attack.
The old composer layers are retained in `Backups/KingRoyalEclipse_PrePL1/`.

### Timing change (approved)
The clip is now **120 frames (5.0 s)** instead of 60 (2.5 s). Release stays at
frame 18, contact at frame 30, and frames 0–54 are unchanged. The sustain now
ends at frame 72 (was 34), and the figure settles to rest by frame 120. Because
the attack's presentation lasts longer, each cast takes about 2.5 s more in
combat. Check whether battle pacing feels acceptable on PC.

### Testing and limits
Offline only: native C tests (timing, bounds, determinism, invalid input), C++
linkage test, GDScript parsing, shader brace/edge checks, debug and release
builds, and eager `RTLD_NOW` loading. No Godot, headless run, shader compile or
screenshots were performed. The staff socket `[-55,-230]` and feet anchor are
estimates. Review on PC: both facings, staff alignment, seal floor placement,
shard and mote flow, contact timing, VFX toggle, cancellation, return to idle,
shared ash defeat and mobile performance. Back up saves and rebuild the native
library before testing.

## Canvas-free rebuild (presentation change, Royal Eclipse only)

Requested: remove the canvas look for every mutant attack except Terra.

- `Scripts/Mutants/KingRoyalEclipseVFX.gd` has no `draw_*` call left. The stream was a filled ribbon with a glow pass and a core pass. Each pass is now one stretched glow per segment between consecutive stream points, with the native widths and fades. The thin joints are covered by the overlap.
- Each shard is a soft violet fill at its centre and four crisp edge streaks around its outline. Motes are pooled glow sprites.
- The stream field shader, the cracked seal shader, timing, native samples and palette are unchanged. Royal Eclipse keeps its violet colours.
- The old wrapper is backed up to `Backups/KingRoyalEclipse_PreCanvas/KingRoyalEclipseVFX.gd.txt`.
- Not run in Godot. Check whether the stream still reads as one continuous ribbon, and whether the shards are too soft at fight scale.
