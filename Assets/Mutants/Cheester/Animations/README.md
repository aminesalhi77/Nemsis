# Cheester's separate animation files

Each JSON file here is the **authoritative** clip for its named action:
`idle.json`, `flex.json`, `hurt.json`, `attack_mecha.json` (Reactor Knuckle) and
`attack_terra.json` (Rindquake). `Cheester_Motion.json` retains shared rig/VFX
settings, legacy clips that have not yet been reworked, and an `animation_files`
manifest. Do not maintain duplicate inline copies of these clips.

`MutantRig.gd` builds the same runtime motion dictionary from inline and split
clips. Each split path is explicitly preloaded in `SPLIT_CLIPS` so imported JSON
resources are included in exports. When converting a new clip, add the JSON,
register its `res://` path in both the manifest and `SPLIT_CLIPS`, and update
static and Godot tests. Duplicate names and unregistered or invalid files fail
rig construction rather than silently falling back.

Legacy generator scripts can overwrite old motion data; do not run them on this
mutant without adapting them to this format and preserving the reworked clips.
Separate files enable detailed authoring but do not by themselves guarantee
quality or connected body parts. PC playback review remains essential.
