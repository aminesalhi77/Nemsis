extends SceneTree
## PC runtime test, not run during static-only authoring.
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
	var visual: Dictionary = MutantVisuals.definition("CrowReactor")
	actor.configure_rig(str(visual["rig"]), str(visual["motion"]))
	actor.rig.auto_flex = false
	actor.rig.personality_motion = "flex"
	actor.play_animation("flex")
	check(actor.rig.personality_motion == "flex_spark", "spark variant selected after capsule")
	actor.rig.seek_time(2.8)
	check(actor.rig._crow_flex != null and actor.rig._crow_flex.get("active"), "spark prop active")
	check(actor.rig._crow_surface != null, "continuous surface retained")
	actor.play_animation("hurt")
	check(not actor.rig._crow_flex.get("active"), "hurt clears spark prop")
	actor.play_animation("defeat")
	actor.rig.seek_time(1.0)
	check(not actor.rig._crow_flex.get("active") and actor.rig._ash_defeat != null, "shared defeat suppresses prop")
	actor.force_revive_for_new_match()
	check(not actor.rig._crow_flex.get("active"), "revival leaves no spark prop")
	actor.free()
	quit(1 if failures else 0)
