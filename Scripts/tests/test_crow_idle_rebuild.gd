extends SceneTree
## PC runtime test; not executed during this static-only authoring turn.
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
	check(actor.rig.motions["idle"]["frames"] == 288, "split idle loaded")
	check(actor.rig._crow_surface != null, "continuous Crow surface remains")
	actor.rig.seek_time(7.5)
	check(actor.rig._crow_idle_field != null and actor.rig._crow_idle_field.visible, "idle field visible")
	actor.play_animation("hurt")
	check(not actor.rig._crow_idle_field.visible, "hurt clears idle field")
	actor.play_animation("defeat")
	actor.rig.seek_time(1.0)
	check(not actor.rig._crow_idle_field.visible and actor.rig._ash_defeat != null, "shared ash clears idle field")
	actor.force_revive_for_new_match()
	check(actor.rig._crow_idle_field.visible, "revival restores idle field")
	actor.free()
	quit(1 if failures else 0)
