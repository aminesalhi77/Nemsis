extends SceneTree
## Manual smoke test; runtime review still required on PC.
var failures := 0
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	check(ClassDB.class_exists("NemsisGraveboundGrasp"), "Rebuild the native library")
	if not ClassDB.class_exists("NemsisGraveboundGrasp"):
		quit(1)
		return
	for flipped: bool in [false, true]:
		var slot := Node2D.new()
		root.add_child(slot)
		slot.position = Vector2(700, 520) if flipped else Vector2(200, 520)
		var actor := CombatSpriteAnimator.new()
		slot.add_child(actor)
		var definition: Dictionary = MutantVisuals.definition("Gravebound")
		actor.configure_rig(str(definition.rig), str(definition.motion))
		actor.scale = Vector2.ONE * actor.suggest_display_scale(180, 340)
		actor.flip_h = flipped
		var target := Vector2(200, 400) if flipped else Vector2(700, 400)
		var director := AttackDirector.new()
		root.add_child(director)
		if not director.start(actor, slot, target, "attack_umbra"):
			check(false, "Could not start Gravebound Grasp")
			director.free()
			slot.free()
			continue
		director.set_process(false)
		var node := director.effect.get_node_or_null("SmokeAndMaterials/GraveboundGrasp") as Node2D
		var axis := director.effect.get_node_or_null("SmokeAndMaterials/GraveboundGrasp/GraspAxis") as Node2D
		var field := director.effect.get_node_or_null("SmokeAndMaterials/GraveboundGrasp/GraspAxis/SpectralWake") as ColorRect
		var hand := director.effect.get_node_or_null("SmokeAndMaterials/GraveboundGrasp/GraspAxis/SpectralHand") as Node2D
		check(is_instance_valid(node) and is_instance_valid(axis) and is_instance_valid(field) and is_instance_valid(hand), "Dedicated Grasp layers exist")
		check(not is_instance_valid(director.effect.get_node_or_null("LightAndFilaments/LibraryMelee")), "Old replacement not stacked")
		check(not is_instance_valid(director.effect.get_node_or_null("SmokeAndMaterials/LibraryExtraProjectile")), "Old extra projectile not stacked")
		if is_instance_valid(node) and is_instance_valid(axis) and is_instance_valid(field) and is_instance_valid(hand):
			var fps := float(director.spec.fps)
			director.sample(10.0 / fps)
			check(node.visible, "Charge appears")
			var mat := field.material as ShaderMaterial
			check(is_zero_approx(float(mat.get_shader_parameter("contact"))), "No contact before impact")
			director.sample(24.0 / fps)
			check(float(mat.get_shader_parameter("reach")) > 0.0 and float(mat.get_shader_parameter("reach")) < 1.0, "Grasp travels")
			var packet: PackedFloat32Array = hand.get("_packet")
			check(packet.size() == 5 * 6 * 4, "Native hand packet is present")
			check(absf(axis.to_local(target).y) < 0.1 and axis.to_local(target).x > 0.0, "Mirrored claw-to-target axis")
			director.sample(30.0 / fps)
			check(float(mat.get_shader_parameter("contact")) > 0.0, "Contact is on the authored frame")
			check(director.effect.commands.is_empty(), "Generic composer suppressed")
			director.effect.effects_enabled = false
			director.sample(30.0 / fps)
			check(not node.visible and not field.is_visible_in_tree(), "Effects toggle hides attack")
			var ref := weakref(node)
			director.free()
			check(ref.get_ref() == null, "Attack cleans up")
		else:
			director.free()
		slot.free()
	print("Native Gravebound Grasp smoke failures: ", failures)
	quit(1 if failures else 0)
