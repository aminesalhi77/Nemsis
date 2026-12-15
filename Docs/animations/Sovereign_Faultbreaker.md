# Crystalline Sovereign — Faultbreaker

## Intent and reference
Faultbreaker is the existing armored dragon's Terra ground-wave attack. He
braces, raises the sword and drives it down, sending a mineral fracture toward
the opponent while staying at his original position. MGG Animator's inspected
viewer source informed the separation of nested animation, timed transport and
VFX; no comparable dragon ground strike was observed in playback, so this is an
original design, not a claim of MGG fidelity. No third-party assets were used;
MyCreativeFX redistribution terms have not been verified.

## Timing, rig and delivery
The editable `Animations/attack_terra.json` has 68 frames at 24 fps: frames
0–20 brace and raise, 20–28 strike, wave release at 28, target contact at 38,
and recovery through frame 68. The existing AttackDirector emits contact once;
visual code never applies damage. Ground-wave MoveChoreography stays at home.
The sword remains under hand → forearm → upper arm → shoulder → torso, with no
independent sword track. Root, hip, legs and boots remain at rest; tail rotations
are limited. A previous static overlap audit flagged left shoulder, sword grip
and tail pivots, so these precautions cannot establish visual continuity. The
existing wave originates at the actor's home ground position, not automatically
at the sampled sword tip: PC review must assess whether the slam convincingly
connects to the fracture, as well as sword grip, shoulder, tail and both facings.
Repair art/rig or presentation if gaps or implausible contact appear.

## VFX and checks
Identity- and move-scoped additions produce amber blade charge, broken floor
sigils, a flash and dust at the wave origin, timed mineral slabs and crystals
along the path, and a broad target eruption with amber fragments at contact.
Existing sword trail, ground-wave crack and earth impact remain supporting layers.
The wave samples each segment's arrival between release and contact; the target
burst is gated by contact. Effects are presentation-only and share the director
clock, disappearing on completion/interruption.

Static checks cover clip separation and loading, selected move scope, contact,
leg and sword tracks, bounded tail and untouched other animations. They do not
execute Godot or prove contact position, gameplay damage, camera/HUD behavior,
continuity, VFX clarity or appearance. On PC test both facings, contact timing,
sword-to-ground connection, camera framing, interruptions and revival. No engine,
headless run or screenshots were used for this step.

## Dedicated native redesign — PC review pending
This attack now calls its own `Scripts/Mutants/SovereignFaultbreakerVFX.gd`,
C phase sampler and C++ binding in `Native/CampaignFX/src/sovereign_faultbreaker*`,
and `Assets/VFX/Shaders/SovereignFaultbreaker.gdshader`. The shader instances
render a charge on the animated sword tip, a traveling ground fracture with
crystal teeth, a contact eruption, dust and flecks. The initial legacy composer,
controller and impact mapping are backed up in `Backups/SovereignFaultbreaker_PreNative/`.
The old generic composer and library impact are suppressed for this move only;
the separate existing WeaponTrail remains. Frames 28 and 38 still own release and
single gameplay contact; the effect itself causes no damage. The ground wave
uses the existing actor home and defender ground anchors, not the sword tip; the
sword-to-ground connection, target placement and fallback target if no ground is
provided need visual inspection. No animation or gameplay rules were changed.

Build the native library again and restart Godot. Back up saves before opening
`Scenes/Dev/SovereignStudio.tscn`; press F6 and choose TERRA / Faultbreaker.
Review both facings, charge attachment, wave travel, slam connection, contact,
VFX toggle, cancellation and GPU cost. Two local bounded shader instances and a
lower-detail mobile path do not guarantee speed or mobile compatibility. Linux
native builds, eager library load, C phase tests, linkage, static parsing and
shader interface checks are not shader compilation or visual/runtime testing.

## Substantial rebuild — PC review pending
The user rejected PR 145's presentation and requested a per-effect minimum of
2,000 source lines. The previous native effect is backed up in
`Backups/SovereignFaultbreaker_PR145/`; the pre-native backup also remains.
The dedicated sources total 2,633 lines including comments and blank lines;
2,078 of those are the profile-bank file, primarily static silhouette data,
not 2,000 lines of simulation logic. No visual quality is implied by the count.

The first stage adds an attack-specific native, deterministic, absolute-frame
fragment sampler and separate faceted geometry renderer. It stages 18 rising
wave rocks, 18 target shards and 10 source fragments; the shader now emphasizes
branching hot cracks rather than duplicating its old triangular rock shapes.
Mobile skips half of the secondary shards while preserving the leading wave.
Release and impact remain on frames 28 and 38; the new fragments apply no damage.
The old single-pass design and these new pieces are not proof of visual quality.

Design references consulted: VFXDoc's authoring guide describes anticipation,
impact, sustain and release, and varying sizes/speeds/rhythms
(https://vfxdoc.readthedocs.io/en/latest/vfx/authoringvfx/). Magic Media's
real-time VFX guide discusses preserving readable timing and profiling particle
density, overdraw and lighting on target hardware
(https://magicmedia.studio/news-insights/how-to-optimize-real-time-vfx-for-pc-console-and-mobile-games/).
These are design references only; no assets or code were copied and no reference
animation is claimed to have been watched.

The static profile bank supplies 256 deterministic variations of tip lean,
shoulder height, facet position and light. Native phase, fragment and profile
bounds/linkage checks, Linux debug/release builds and eager loading passed.
No Godot or visual test has been run. The base home/target anchors still need
a PC check for sword-to-ground connection, both directions, impact timing,
scrubbing, cancellation, VFX toggle, visual quality and GPU cost. Back up saves
and rebuild the native extension before opening Sovereign Studio.

## Canvas-free shards (presentation change, Crownfall fragments)

Requested: no canvas look for any mutant attack except Terra. This was the last canvas draw in the Crownfall attack. The wrapper and the native samples are unchanged.

- `Scripts/Mutants/SovereignFaultbreakerFragments.gd` has no `draw_*` call. Each faceted shard is one pooled `Sprite2D` that uses a generated mask texture (red = left lit plane, green = right lit plane, blue = dark base).
- `Assets/VFX/Shaders/SovereignFaultbreakerShard.gdshader` colours each shard with per-instance tints: the two lit planes and the base. The plane tints keep the old heat, colour and lit-face brightness rules.
- Each shard's glint is a pooled additive glow sprite along its tip-to-base ridge, which is the line the old shard drew.
- Mobile still thins the secondary shards from index 18 on.
- Fidelity note: the outline is one of three baked silhouettes, chosen by index. The packet's per-shard shoulder offsets (indices 8 to 12) no longer change it. Every other packet value still drives position, size, angle, opacity, heat, and the lit-face brightness.
- The old helper is backed up to `Backups/SovereignFaultbreaker_PreCanvas/SovereignFaultbreakerFragments.gd.txt`.
- Not run in Godot. Check on a PC and a mobile build that the shard silhouettes read as faceted crystal, and that the glints are not too strong.
