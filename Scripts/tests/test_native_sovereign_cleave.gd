extends SceneTree
## Manual Godot smoke test, no battle rewards or save mutations.
var failures := 0
func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	check(ClassDB.class_exists("NemsisSovereignCleave"), "Native cleave class missing: rebuild library")
	if not ClassDB.class_exists("NemsisSovereignCleave"):
		quit(1)
		return
	for flipped: bool in [false, true]:
		var slot := Node2D.new()
		root.add_child(slot)
		slot.position = Vector2(700, 520) if flipped else Vector2(200, 520)
		var actor := CombatSpriteAnimator.new()
		slot.add_child(actor)
		var definition: Dictionary = MutantVisuals.definition("CrystallineSovereign")
		actor.configure_rig(str(definition.rig), str(definition.motion))
		actor.scale = Vector2.ONE * actor.suggest_display_scale(180, 340)
		actor.flip_h = flipped
		var target := Vector2(200, 400) if flipped else Vector2(700, 400)
		var director := AttackDirector.new()
		root.add_child(director)
		if not director.start(actor, slot, target, "attack_prism"):
			check(false, "Could not start Sovereign's Cleave")
			director.free()
			slot.free()
			continue
		director.set_process(false)
		var fx := director.effect.get_node_or_null("LightAndFilaments/NativeSovereignCleave") as Node2D
		check(is_instance_valid(fx), "Native effect exists")
		var energy := director.effect.get_node_or_null("LightAndFilaments/SovereignEnergy") as ColorRect
		var charge := director.effect.get_node_or_null("LightAndFilaments/SovereignCharge") as ColorRect
		check(is_instance_valid(energy) and is_instance_valid(charge), "Shader layers exist")
		check(not is_instance_valid(director.effect.get_node_or_null("LightAndFilaments/LibraryMelee")), "Old melee layer replaced")
		check(not is_instance_valid(director.effect.get_node_or_null("LightAndFilaments/LibraryExtraMelee")), "Old extra layer replaced")
		if is_instance_valid(fx):
			var contact: float = float(director.spec.impact) / float(director.spec.fps)
			director.sample(contact - 0.3)
			check(fx.visible, "Native clock active")
			if is_instance_valid(charge):
				check(charge.visible, "Charge shader visible before contact")
			director.sample(contact)
			check(fx.visible, "Contact visible")
			var phases: Variant = fx.call("get_phase_values")
			check(phases is PackedFloat32Array and phases.size() == 6, "Native phase contract")
			if phases is PackedFloat32Array and phases.size() == 6:
				check(float(phases[3]) > 0.0, "Impact phase is aligned with contact")
			if is_instance_valid(energy):
				check(energy.visible, "Energy shader visible at contact")
				check(energy.get_global_rect().get_center().distance_to(target) < 0.1, "Shader layer anchored at target")
				var mat := energy.material as ShaderMaterial
				check(is_equal_approx(float(mat.get_shader_parameter("facing")), -1.0 if flipped else 1.0), "Shader mirrored")
			director.effect.effects_enabled = false
			director.sample(contact)
			check(not fx.visible, "VFX toggle hides native effect")
			if is_instance_valid(energy) and is_instance_valid(charge):
				check(not energy.visible and not charge.visible, "VFX toggle hides shader layers")
			var ref := weakref(fx)
			director.free()
			check(ref.get_ref() == null, "Native effect freed with director")
		else:
			director.free()
		slot.free()
	print("Native Sovereign cleave smoke failures: ", failures)
	quit(1 if failures else 0)
