# Wolfskin Warden — planted hit recoil

## Intent and reference
The existing human warrior absorbs a hit through his torso, followed by head,
sword arm, pelt and hair. He remains planted and regains his stance; this is a
reaction, not a new mutant or an attack. The MGG Animator skill was reread:
inspected source illustrates nested transform and effect timing. No comparable
warrior hurt playback was watched, so this is original choreography, not a copy.
No third-party assets were used; MyCreativeFX redistribution terms are unverified.

## Rig, timing and combat
The separate `Animations/hurt.json` is 18 frames at 24 fps. Frames 0–3 move the
torso back in native-left local space; 3–7 let the head, arm and pelt follow;
7–12 counterbalance; 12–18 settle. Explicit keys preserve lag because missing
channels return to rest. Root, hip, legs, boots, sword and wolf cowl have no
independent tracks. Cowl follows head → torso; sword follows hand → forearm →
upper arm → torso. The existing controller plays hurt only on living defenders;
killing blows use shared ash defeat. Same-state hurt requests are ignored, and
existing 0.08-second entry and 0.12-second idle blending remain. The end of an
attacker's presentation can interrupt the hurt tail, requiring PC battle review.

The torso and hip are separate root children. A rest-pivot alpha audit flagged
neck, cowl, pelt, arm and sword grip; offsets mean this is not proof of a gap,
but parenting and modest rotations cannot prove connection. The chest effect is
anchored to estimated master point [840, 700] on the moving torso. It has not
been rendered: inspect its placement and the waist, neck, cowl, pelt, grip and
boots in both facings on PC; repair art/rig if cutouts separate or intersect.

## Effect and verification
`WardenHurtFlecks.gd` draws a brief muted impact arc with dust/fur-like motes;
it samples the hurt clock and hides for other states. It is visual-only and adds
no audio or damage. Static guards check split loading, phase timing, planted
tracks, hierarchy, identity-scoped effect and unchanged other clips. They cannot
verify runtime, hit blends, effect placement, seam continuity or visual quality.
No Godot, headless engine or screenshots were run. PC review should include
rapid repeated hits, interruptions, shared defeat, revival and combat framing.
