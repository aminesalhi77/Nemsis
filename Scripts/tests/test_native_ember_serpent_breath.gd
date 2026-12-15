extends SceneTree
## Manual Godot smoke test; no rewards or gameplay damage.
var failures := 0
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	check(ClassDB.class_exists("NemsisSerpentBreath"), "Rebuild the native library")
	if not ClassDB.class_exists("NemsisSerpentBreath"):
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
		if not director.start(actor, slot, target, "attack_pyro"):
			check(false, "Could not start Ember Serpent Breath")
			director.free()
			slot.free()
			continue
		director.set_process(false)
		var node := director.effect.get_node_or_null("SmokeAndMaterials/EmberSerpentBreath") as Node2D
		var field := director.effect.get_node_or_null("SmokeAndMaterials/EmberSerpentBreath/BreathFlow/FireField") as ColorRect
		check(is_instance_valid(node) and is_instance_valid(field), "Dedicated Ember Serpent Breath layers exist")
		check(not is_instance_valid(director.effect.get_node_or_null("LightAndFilaments/LibraryImpact")), "Old generic impact not stacked")
		if is_instance_valid(node) and is_instance_valid(field):
			var fps: float = float(director.spec.fps)
			director.sample(12.0 / fps)
			check(node.visible and field.visible, "Charge enabled")
			var mat := field.material as ShaderMaterial
			check(is_zero_approx(float(mat.get_shader_parameter("contact"))), "No target contact before impact")
			director.sample(29.0 / fps)
			check(float(mat.get_shader_parameter("reach")) > 0.0 and float(mat.get_shader_parameter("reach")) < 1.0, "Flame travels towards target")
			director.sample(float(director.spec.impact) / fps)
			check(float(mat.get_shader_parameter("contact")) > 0.0, "Contact aligns with hit")
			var flow := node.get_node("BreathFlow") as Node2D
			check(absf(flow.to_local(target).y) < 0.1 and flow.to_local(target).x > 0.0, "Jaw to target alignment")
			check(director.effect.commands.is_empty(), "Legacy composer suppressed")
			director.effect.effects_enabled = false
			director.sample(float(director.spec.impact) / fps)
			check(not node.visible and not field.is_visible_in_tree(), "Effects toggle hides native shader")
			var ref := weakref(field)
			director.free()
			check(ref.get_ref() == null, "Effect freed with director")
		else:
			director.free()
		slot.free()
	print("Native Ember Serpent Breath smoke failures: ", failures)
	quit(1 if failures else 0)
