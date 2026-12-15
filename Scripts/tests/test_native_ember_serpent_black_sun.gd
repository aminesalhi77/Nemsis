extends SceneTree
## Manual PC smoke test; the effect itself does not deal damage.
var failures := 0
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	check(ClassDB.class_exists("NemsisSerpentBlackSun"), "Rebuild native library")
	if not ClassDB.class_exists("NemsisSerpentBlackSun"):
		quit(1)
		return
	for flipped: bool in [false, true]:
		var slot := Node2D.new()
		root.add_child(slot)
		slot.position = Vector2(700, 520) if flipped else Vector2(200, 520)
		var actor := CombatSpriteAnimator.new()
		slot.add_child(actor)
		var definition: Dictionary = MutantVisuals.definition("EmberSerpent")
		actor.configure_rig(str(definition.rig), str(definition.motion))
		actor.scale = Vector2.ONE * actor.suggest_display_scale(180, 340)
		actor.flip_h = flipped
		var target := Vector2(200, 400) if flipped else Vector2(700, 400)
		var director := AttackDirector.new()
		root.add_child(director)
		if not director.start(actor, slot, target, "attack_umbra"):
			check(false, "Could not start Black Sun")
			director.free()
			slot.free()
			continue
		director.set_process(false)
		var node := director.effect.get_node_or_null("SmokeAndMaterials/EmberSerpentBlackSun") as Node2D
		var orb := director.effect.get_node_or_null("SmokeAndMaterials/EmberSerpentBlackSun/EclipseOrb") as ColorRect
		var impact := director.effect.get_node_or_null("SmokeAndMaterials/EmberSerpentBlackSun/ContactCorona") as ColorRect
		check(is_instance_valid(node) and is_instance_valid(orb) and is_instance_valid(impact), "Black Sun layers exist")
		check(not is_instance_valid(director.effect.get_node_or_null("LightAndFilaments/LibraryImpact")), "Generic impact suppressed")
		if is_instance_valid(node) and is_instance_valid(orb) and is_instance_valid(impact):
			var fps := float(director.spec.fps)
			director.sample(48.0 / fps)
			check(orb.visible and not impact.visible, "Orb releases before contact")
			var start := orb.global_position + orb.size * 0.5
			director.sample(60.0 / fps)
			var halfway := orb.global_position + orb.size * 0.5
			check(halfway.distance_to(target) < start.distance_to(target), "Detached orb travels towards target")
			check(not impact.visible, "No impact before contact")
			director.sample(72.0 / fps)
			check(impact.visible, "Contact burst appears on impact")
			check(director.effect.commands.is_empty(), "Legacy composer suppressed")
			director.effect.effects_enabled = false
			director.sample(72.0 / fps)
			check(not node.visible and not orb.is_visible_in_tree(), "Effects toggle hides effect")
			var ref := weakref(node)
			director.free()
			check(ref.get_ref() == null, "Effect freed with director")
		else:
			director.free()
		slot.free()
	print("Black Sun smoke failures: ", failures)
	quit(1 if failures else 0)
