extends SceneTree
## PC runtime test; not executed during the static-only authoring session.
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
	var visual: Dictionary = MutantVisuals.definition("CrystallineSovereign")
	actor.configure_rig(str(visual["rig"]), str(visual["motion"]))
	actor.rig.auto_flex = false
	actor.play_animation("flex")
	check(actor.rig.personality_motion == "flex", "rebuilt flex is selected")
	actor.rig.seek_time(1.4)
	check(actor.rig._sovereign_flex_aura.visible, "crown visible at challenge")
	check((actor.rig.bones["sword"] as Bone2D).get_parent() == actor.rig.bones["hand_l"], "sword follows hand")
	actor.play_animation("hurt")
	check(not actor.rig._sovereign_flex_aura.visible, "hurt clears crown")
	actor.play_animation("defeat")
	actor.rig.seek_time(1.0)
	check(not actor.rig._sovereign_flex_aura.visible, "defeat clears crown")
	actor.force_revive_for_new_match()
	check(not actor.rig._sovereign_flex_aura.visible, "revival does not leave stale crown")
	actor.free()
	quit(1 if failures else 0)
