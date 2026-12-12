# Dread Cavalier — Spectral Salute personality flex

## Intent and reference
The armored skeletal rider acknowledges an unseen challenger; the spectral horse
answers with a nod. It is a random personality animation, not a muscle flex or
attack. The MGG Animator skill was reread: inspected viewer source illustrates
nested transforms and separate effects, but no comparable mounted flex playback
was observed. The performance and procedural crest are original. No MGG or
MyCreativeFX assets were used; MyCreativeFX game redistribution terms remain
unverified.

## Timing and rig
The dedicated `Animations/flex.json` is 120 frames at 24 fps, non-looping.
Frames 0–30 lift the horse's head and raise the rider's free arm slightly;
30–65 hold the salute; 65–95 nod and lower the arm; 95–120 settle. Root,
horse body, leg tracks, rider torso, scythe-side arm/hand and scythe are not
animated independently. Existing hierarchy keeps the weapon with its hand.
Normal auto-flex chooses this personality; it causes no damage.

The cutout rig remains vulnerable: a rest-pose audit found no parent-child
alpha overlap within 30 pixels of several configured pivots including rider,
shoulders, grip and horse neck/head. Pivots can be offset from actual seams,
so this neither proves a visible gap nor proves continuity. Restrained angles
and existing seam supports do not fix missing overlap. PC review must inspect
the raised arm/hand, rider seat, horse neck, scythe grip, cloak and both facings;
repair artwork or pivots if disconnected.

## VFX and verification
The existing purple ambience and horse-head flex accent remain. New violet arcs
and motes form a crest behind the mount during the hold, sampled from the flex
clock and hidden outside flex. The existing idle-only ground haze hides during
flex. No gameplay damage or shared ash defeat behavior changes.

Static checks cover clip registration, idle/other clip preservation, pose bounds,
parent hierarchy and scoped field. They cannot prove rendered continuity,
flooring, effect layering, interruptions or runtime behavior. No Godot,
headless engine or screenshots were run. PC review should include idle-to-flex,
attack/hurt interruption, shared defeat and revival, both facings and readability.
