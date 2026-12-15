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

## Dedicated native redesign — awaiting PC review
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

## Quality rebuild — prototype available for PC review
The user requested a more substantive implementation and a 2,000-line
attack-specific source target. The first stage replaces the shader's repeated
flat stones with a dedicated deterministic C terrain sampler and individual
beveled markers, emissive runes and independently moving stone chips. The
previous native effect is backed up in `Backups/GraveboundTremor_PR146/`;
the earlier pre-native presentation remains separately backed up. The ground
shader still owns the fissure, mist and contact, without duplicating its former
shader markers. Release 18, contact 30 and gameplay are untouched.

The next stage adds a separate deterministic spirit sampler and renderer:
traveling grave wisps, post-contact wisps and small drifting motes have distinct
lifetimes, spawn gates and trajectories. A separate local ritual shader adds a
gathering seal and a contact-gated plume and ring, with radial edge fades to
avoid visible rectangular bounds. The dedicated production source currently has
757 lines including comments and blanks, not 2,000 lines of attack-specific
logic. The user requested to review this prototype before that target is met; further
work is required. Do not inflate the count with data tables or present this as
user-approved quality.
Native debug/release builds, eager loads, deterministic terrain and spirit
phase/bounds and C/C++ linkage checks plus static parsing passed. Godot shader compilation,
visual appearance, both facings, marker/floor alignment, cancellation, effects
toggle and GPU/device performance have not been verified. Back up saves and
rebuild the native library before any eventual PC test.

## Canvas-free tremor (presentation change, Gravebound Tremor)

Requested: no canvas look for any mutant attack except Terra. This covers the two canvas helpers of the Gravebound Tremor attack. The wrapper, shader and native samples are unchanged.

- `Scripts/Mutants/GraveboundTremorTerrain.gd` has no `draw_*` call. Each grave marker and stone chip is one pooled `Sprite2D`. A generated mask (red = face, green = bevelled side, blue = fracture line) is coloured per instance by the new `Assets/VFX/Shaders/GraveboundTremorStone.gdshader`. Marker edges and the two rune strokes are stretched glow strokes (edges normal blend, runes additive).
- The three marker asymmetries (by index % 3) and the chip shape are baked into the masks. The packet's per-object sizes, angles and glow still drive position, size and tint.
- `Scripts/Mutants/GraveboundTremorSpirits.gd` has no `draw_*` call. Each wisp is a stretched soft glow with an additive core. Each mote is a stretched glow.
- Mobile still thins the same secondary objects (terrain index 12 and up, spirits index 20 and up, on odd indexes).
- Backups: `Backups/GraveboundTremor_PreCanvas/GraveboundTremorTerrain.gd.txt` and `GraveboundTremorSpirits.gd.txt`.
- Not run in Godot. Check the marker silhouettes, rune strokes and wisp brightness on PC and mobile.
