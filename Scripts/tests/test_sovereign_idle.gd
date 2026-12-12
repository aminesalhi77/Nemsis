extends SceneTree
## Intended for later PC runtime review; no Godot execution in this workspace.
var failures: int = 0
func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var actor := CombatSpriteAnimator.new()
	root.add_child(actor)
	actor.set_process(false)
	var visual: Dictionary = MutantVisuals.definition("CrystallineSovereign")
	actor.configure_rig(str(visual["rig"]), str(visual["motion"]))
	actor.rig.auto_flex = false
	check(actor.rig.motions["idle"]["frames"] == 96, "split idle loaded")
	check((actor.rig.bones["sword"] as Bone2D).get_parent() == actor.rig.bones["hand_l"], "sword follows hand")
	actor.rig.seek_time(0.0)
	var left: Transform2D = (actor.rig.bones["boot_l"] as Bone2D).transform
	var right: Transform2D = (actor.rig.bones["boot_r"] as Bone2D).transform
	for t in [0.75, 1.5, 2.25, 3.0, 4.5, 5.25]:
		actor.rig.seek_time(t)
		check((actor.rig.bones["boot_l"] as Bone2D).transform == left and (actor.rig.bones["boot_r"] as Bone2D).transform == right, "idle keeps leg bones planted")
	check(actor.rig._sovereign_idle_aura != null and actor.rig._sovereign_idle_aura.visible, "idle field visible")
	actor.play_animation("hurt")
	check(not actor.rig._sovereign_idle_aura.visible, "idle field stops during hurt")
	actor.play_animation("defeat")
	actor.rig.seek_time(1.0)
	check(actor.rig._ash_defeat != null and not actor.rig._sovereign_idle_aura.visible, "shared defeat suppresses idle field")
	actor.force_revive_for_new_match()
	check(actor.rig._ash_defeat == null and actor.rig._sovereign_idle_aura.visible, "revive restores idle field")
	actor.free()
	quit(1 if failures else 0)
