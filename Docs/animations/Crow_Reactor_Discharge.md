# Crow Reactor — Reactor Discharge (Mecha)

## Design and evidence
Crow Reactor is a crow-headed mechanic carrying a green reactor. This ranged
attack braces, charges at the right claw, releases a contained ion column and
recoils under pressure. It remains an original design; the MGG Animator skill
was reread. Its inspected source demonstrates coordinating nested poses, timed
effects and transport, but no comparable attack playback was observed. No MGG
assets or source were copied; MyCreativeFX redistribution terms are unverified
and no assets were incorporated.

## Sequence and integration
The dedicated `Animations/attack_mecha.json` remains 96 frames at 24 fps:
- 0–27: planted wind-up and head/pack lag; charge gathers at the mapped claw.
- 28: release; the reactor column reaches across the arena.
- 44: target contact; the existing director emits one contact event/damage.
- 44–58: held discharge; thereafter recoil, vent impression and settle to 96.

The actor stays at home because its delivery is ranged. Release 28, impact 44,
sustain 58, right-claw socket, combat HUD/zoom and selected-gene routing remain
unchanged. The legacy inline `attack`, other catalog clips, personality clips
and shared ash defeat remain independent and unchanged.

## Rig and effects
Root and leg tracks stay at rest, while torso/head/pack and arm/forearm/claw
control tracks create the brace, release and secondary recoil. The single
continuous UV-warped image remains: these tracks do not create real joints. It
was called better but not fully approved; articulation, footprint and claw socket
alignment need PC review. Existing Mecha-only charge, smoky ion column, sparks
and impact remain. Three expanding green arcs add a distinct target impact
accent, sampled from the same clock and scoped to Crow's Mecha identity.

**Plan correction:** the existing ranged VFX target is a torso-height aim point,
not the defender's feet. The added arcs are therefore target-centered, **not a
verified floor ring**; no new target-foot anchor or ground effect was built.
A properly placed arena-floor ring requires plumbing the defender ground point
through the presentation context. Check the column's claw origin, target contact,
impact rings, compositing and both facings on PC, including attack interruption,
HUD/zoom, one damage event and returning to idle. Static sampled warp/mapper
checks cannot prove rendering, a connected silhouette, landing, grounding or
actual gameplay behavior. No Godot, headless engine or screenshots were run.
