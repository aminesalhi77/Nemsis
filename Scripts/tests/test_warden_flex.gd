extends SceneTree
## PC runtime test; not run during static-only authoring.
var failures: int = 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var actor := CombatSpriteAnimator.new()
	root.add_child(actor)
	actor.set_process(false)
	var visual: Dictionary = MutantVisuals.definition("WolfskinWarden")
	actor.configure_rig(str(visual["rig"]), str(visual["motion"]))
	actor.rig.auto_flex = false
	actor.play_animation("flex")
	check(actor.rig.motions["flex"]["frames"] == 72, "split flex loaded")
	actor.rig.seek_time(1.2)
	check(actor.rig._warden_flex_spirit != null and actor.rig._warden_flex_spirit.visible, "spirit field visible during flex")
	check((actor.rig.bones["wolf_cowl"] as Bone2D).get_parent() == actor.rig.bones["head"], "cowl follows head")
	check((actor.rig.bones["sword"] as Bone2D).get_parent() == actor.rig.bones["hand_l"], "sword follows hand")
	actor.play_animation("hurt")
	check(not actor.rig._warden_flex_spirit.visible, "hurt clears spirit field")
	actor.play_animation("defeat")
	check(not actor.rig._warden_flex_spirit.visible, "defeat clears spirit field")
	actor.force_revive_for_new_match()
	check(not actor.rig._warden_flex_spirit.visible, "revival leaves no flex field")
	actor.free()
	quit(1 if failures else 0)
