extends SceneTree
## Manual Godot smoke test; no rewards, saves or gameplay damage.
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	check(ClassDB.class_exists("NemsisKingRoyalEclipse"), "Rebuild the native library")
	if not ClassDB.class_exists("NemsisKingRoyalEclipse"):
		quit(1)
		return
	for flipped: bool in [false, true]:
		var slot := Node2D.new()
		root.add_child(slot)
		slot.position = Vector2(700, 520) if flipped else Vector2(200, 520)
		var actor := CombatSpriteAnimator.new()
		slot.add_child(actor)
		var definition: Dictionary = MutantVisuals.definition("SkeletonKing")
		actor.configure_rig(str(definition.rig), str(definition.motion))
		actor.scale = Vector2.ONE * actor.suggest_display_scale(180, 340)
		actor.flip_h = flipped
		var target := Vector2(200, 400) if flipped else Vector2(700, 400)
		var director := AttackDirector.new()
		root.add_child(director)
		if not director.start(actor, slot, target, "attack_umbra"):
			check(false, "Could not start Royal Eclipse")
			director.free()
			slot.free()
			continue
		director.set_process(false)
		check(int(director.spec.frames) == 120, "Royal Eclipse uses the 120-frame clip")
		var node := director.effect.get_node_or_null("SmokeAndMaterials/KingRoyalEclipse") as Node2D
		check(is_instance_valid(node), "Dedicated Royal Eclipse layer exists")
		check(not is_instance_valid(director.effect.get_node_or_null("LightAndFilaments/LibraryImpact")), "Old generic impact not stacked")
		var fps: float = float(director.spec.fps)
		director.sample(10.0 / fps)
		check(director.effect.commands.is_empty(), "Legacy composer suppressed")
		director.sample(30.0 / fps)
		check(is_instance_valid(node) and node.visible, "Contact frame shows the eclipse layer")
		director.sample(120.0 / fps)
		check(is_instance_valid(node), "Layer survives to the final frame")
		slot.free()
		director.free()
	if failures == 0:
		print("Royal Eclipse smoke test checks passed")
	quit(failures)
