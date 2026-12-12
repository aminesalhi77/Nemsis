# Crow Reactor — Reactor Recoil hurt

## Intent and reference
Crow Reactor is a crow-headed mechanic carrying a green reactor. A living Crow
recoils when hit; this is not a separate death. The MGG Animator skill was
reread. Inspected viewer source demonstrates coordinated nested motion and
separate sampled effects; no comparable hurt playback was observed. This motion
and its procedural pressure pulse are original. No MGG or MyCreativeFX assets
were copied; MyCreativeFX redistribution remains unverified.

## Motion and effects
The separate `Animations/hurt.json` is 36 frames at 24 fps. Frames 0–3 are a
sharp torso/arm recoil, 3–7 delay the head and pack, 7–20 counter and recover,
and 20–36 settle. Root and legs stay at rest. The torso, head, pack, arms,
forearms and claws use staggered control keys; this is still one UV-warped
image rather than a genuinely articulated skeleton. It was previously called
better, not fully approved. Check silhouette, ground contact and both facings
on PC; static warp checks cannot prove continuity or visual quality.

The existing vent leak and sparks remain, with a brief green arc pulse in the
hurt-only vent branch. The vent position follows the existing mapped pack
anchor, which needs visual review. Effect sampling is cosmetic and adds no
combat damage. The controller continues to select hurt for living defenders and
shared inherited ash defeat for lethal damage. Existing rapid successive hits
may not restart an already-playing hurt state; this task does not change shared
combat state behavior. Other animations and the shared ash defeat remain intact.

## Verification
Static contracts check split registration, other clips, scoped pressure effect,
clock/timings, mapped ambient and sampled surface warp. No engine runtime,
headless Godot or screenshots were used. PC review should include impact timing,
interruptions, repeated hits, vent placement, continuity, both facings, lethal
shared defeat and revival.
