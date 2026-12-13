# Animation Masterclass: measured reference and Nemsis design

## Scope and limits
Scanned **566 specimen directories** from a locally supplied MGG Animator checkout. The counts below describe its data and fan viewer, not verified rules of the original game. An automated structure scan is **not** a visual review of every animation. Death is generated separately by the viewer, not inferred from a nonexistent death.xml. No source art, audio or reference data is included.

Root frame counts include `rep` expansions; nominal ticks sum `(framerate + delay) * (rep + 1)` at the viewer’s 30 ticks/second. These are structural estimates: loop settings, random delays, playback speed and nested timelines can affect actual duration. Per-file median key gap is measured between adjacent distinct keyed frames within composites; it is not an easing curve. A sprite-swap flag means a nested Sprite has distinct frame image-rectangle lists; it does **not** prove a head or weapon swapped. Blur means at least one blurX/blurY tag anywhere in the tree; it does **not** imply a distinct weapon-blur image.

| Clip | Files | Root frames median (p10–p90) | Nominal viewer ticks median (p10–p90) | Nested composites median (p10–p90) | Per-file median key gap | Files with sprite-frame image changes | Files with blur tags |
|---|---:|---|---|---|---|---:|---:|
| stand | 566 | 100 (p10 60, p90 128; min 5, max 361) | 134 (p10 70, p90 679; min 5, max 1180) | 47 (p10 21, p90 123; min 3, max 654) | 9 (p10 4, p90 46; min 1, max 64) | 109/566 | 10/566 |
| attack1 | 566 | 94 (p10 72, p90 119; min 34, max 190) | 94 (p10 72, p90 119; min 34, max 190) | 100 (p10 35, p90 246; min 4, max 804) | 4 (p10 2, p90 7; min 1, max 39) | 139/566 | 466/566 |
| attack1p | 566 | 115 (p10 96, p90 134; min 49, max 198) | 115 (p10 96, p90 134; min 49, max 198) | 125 (p10 40, p90 295; min 6, max 1255) | 4 (p10 2, p90 7; min 1, max 28) | 158/566 | 469/566 |
| attack2 | 566 | 95 (p10 71, p90 120; min 33, max 200) | 95 (p10 71, p90 120; min 33, max 200) | 101 (p10 37, p90 233; min 4, max 1634) | 4 (p10 2, p90 7; min 1, max 35) | 149/566 | 466/566 |
| attack2p | 566 | 115 (p10 92, p90 136; min 41, max 227) | 115 (p10 92, p90 136; min 41, max 227) | 124.5 (p10 43, p90 305; min 6, max 2179) | 4 (p10 2, p90 7; min 1, max 48) | 152/566 | 467/566 |
| hit | 566 | 15 (p10 12, p90 17; min 3, max 120) | 15 (p10 12, p90 17; min 3, max 120) | 27 (p10 17, p90 58; min 1, max 248) | 14 (p10 3, p90 15; min 1, max 57) | 80/566 | 2/566 |
| attack11 | 1 | 80 (p10 80, p90 80; min 80, max 80) | 80 (p10 80, p90 80; min 80, max 80) | 42 (p10 42, p90 42; min 42, max 42) | 4 (p10 4, p90 4; min 4, max 4) | 0/1 | 0/1 |
| hesitation | 1 | 148 (p10 148, p90 148; min 148, max 148) | 148 (p10 148, p90 148; min 148, max 148) | 37 (p10 37, p90 37; min 37, max 37) | 4 (p10 4, p90 4; min 4, max 4) | 0/1 | 0/1 |
| hit1 | 1 | 50 (p10 50, p90 50; min 50, max 50) | 50 (p10 50, p90 50; min 50, max 50) | 31 (p10 31, p90 31; min 31, max 31) | 4 (p10 4, p90 4; min 4, max 4) | 0/1 | 0/1 |
| special | 4 | 97 (p10 89, p90 272; min 89, max 272) | 316.5 (p10 202, p90 435; min 202, max 435) | 65 (p10 56, p90 88; min 56, max 88) | 4.5 (p10 4, p90 11; min 4, max 11) | 1/4 | 1/4 |
| stand_special | 1 | 67 (p10 67, p90 67; min 67, max 67) | 67 (p10 67, p90 67; min 67, max 67) | 36 (p10 36, p90 36; min 36, max 36) | 6 (p10 6, p90 6; min 6, max 6) | 1/1 | 0/1 |

Effect type elements in parsed `fx*.xml` fragments: flash: 4226, move: 3700, fade: 2785, sprite: 716, color: 61.
Nested sprite attributes found: autoLoop: 5069, rndDelay: 4018, minDelay: 2644, loopFrame: 38. Blur tags: {'blurX': 16397, 'blurY': 12476}.
Parse errors: 0.

## Viewer techniques, not universal artistic rules
- **Stand:** nested sprites can have their own frame clocks, keyframes, loops, delays and optional random delay. Composite layers interpolate translation, rotation, scale, alpha and color; visibility and frame image selection are discrete. Different specimens use different arrangements.
- **Attack:** root frame tags can mark start, arrival, impact and return. The viewer may apply transport and separately configured effects; impact labels do not establish actual gameplay damage or a universal number of hits. Some trees contain blur tags. Do not assume blur is an independent weapon texture.
- **Hurt:** hit clips are separately listed; their distributions are above. The data does not establish a universal pose or expression swap. A visual/art review is needed to identify head layers.
- **Death:** the viewer has a separate death effect manager; Nemsis retains its shared grey-ash defeat. Its exact original-game implementation is not established.
- **Timing:** the inspected viewer interpolates keyed composites linearly; frame holds, nested clocks, start/end behavior and configured frame delays matter. Its render code interprets frame blur using multiple offset renders; this differs from a temporal ghosting shader.

## Nemsis implementation principles
Preserve authored contact timing, attachment hierarchy, explicit presentation-only effects and the shared defeat. Add opt-in effect layers rather than assuming every fighter has a weapon or alternate expression. Use original artwork, not reference assets. No visual quality, runtime or parity claim is established by this analysis; review animation, clipping, blend, mirroring and performance on PC.

The new batched impact stamp is contact-clocked. Equipment-authored clips can draw a sampled Line2D socket trail and a slash stamp. Melee/leap cutout rigs can show a brief shader-smoothed duplicate in the three frames before impact when sampled socket displacement exceeds a threshold; this is a heuristic, not a measurement of the fastest frame or exact viewer blur. Surface-only/hidden cutouts are skipped. Attack expression swapping is opt-in clip metadata (`expression` with `part`, `texture`, `start`, `end`); no alternate expression art is inferred or supplied. These features reuse the current Nemsis rig, not a new hierarchical player.

## Methodology
The companion `Scripts/Tools/analyze_reference_anims.py` enumerates every non-FX XML clip per folder, aggregates root-frame repeats and delays, nested Composite counts, changed image rectangles, blur tags and FX types. Its input path must be supplied; reference data is not vendored. `fx*.xml` files contain multiple top-level elements and are parsed inside a synthetic root. See the script for exact definitions.
