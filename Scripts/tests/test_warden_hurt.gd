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
	actor.play_animation("hurt")
	check(actor.rig.state == "hurt" and actor.rig.motions["hurt"]["frames"] == 18, "split hurt plays")
	actor.rig.seek_time(0.09)
	check(actor.rig._warden_hurt_flecks != null and actor.rig._warden_hurt_flecks.visible, "hurt flecks visible")
	check((actor.rig.bones["wolf_cowl"] as Bone2D).get_parent() == actor.rig.bones["head"], "cowl follows head")
	check((actor.rig.bones["sword"] as Bone2D).get_parent() == actor.rig.bones["hand_l"], "sword follows hand")
	actor.play_animation("defeat")
	check(not actor.rig._warden_hurt_flecks.visible, "defeat clears hurt flecks")
	actor.force_revive_for_new_match()
	check(not actor.rig._warden_hurt_flecks.visible, "revival leaves no hurt flecks")
	actor.free()
	quit(1 if failures else 0)
