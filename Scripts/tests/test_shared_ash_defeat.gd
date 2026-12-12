extends SceneTree
## For later PC testing. Do not execute Godot in this workspace.
var failures: int = 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for identity in ["Cheester", "Pyro", "CrowReactor", "EmberSerpent", "Unrigged"]:
		var actor := CombatSpriteAnimator.new()
		root.add_child(actor)
		actor.set_process(false)
		var definition: Dictionary = MutantVisuals.definition(identity)
		actor.configure_rig(str(definition["rig"]), str(definition["motion"]))
		actor.rig.auto_flex = false
		var artwork: CanvasItem = actor.rig._crow_surface if actor.rig._crow_surface else actor.rig._art_layer
		var original: Color = artwork.modulate
		actor.play_animation("defeat")
		actor.rig.seek_time(0.1)
		check(actor.rig.motions["defeat"]["label"] == "Shared ash defeat", identity + ": shared clip")
		check(actor.rig._ash_defeat != null and actor.rig.defeat_debris == null, identity + ": ash not colored fragments")
		actor.rig.seek_time(1.1)
		check(artwork.modulate.a < 0.01 and actor.rig._ash_defeat._specks.size() == 96, identity + ": body fades")
		actor.force_revive_for_new_match()
		check(actor.rig._ash_defeat == null and artwork.modulate == original, identity + ": revive restores")
		actor.free()
	quit(1 if failures else 0)
