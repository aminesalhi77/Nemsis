extends SceneTree
## Manual editor/CLI smoke test. It does not deal damage or write saves directly.
var failures := 0
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	check(ClassDB.class_exists("NemsisSovereignFaultbreaker"), "Rebuild native library")
	if not ClassDB.class_exists("NemsisSovereignFaultbreaker"):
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
		var ground := Vector2(200, 520) if flipped else Vector2(700, 520)
		var director := AttackDirector.new()
		root.add_child(director)
		if not director.start(actor, slot, ground + Vector2(0, -100), "attack_terra", ground):
			check(false, "Could not start Faultbreaker")
			director.free()
			slot.free()
			continue
		director.set_process(false)
		var node := director.effect.get_node_or_null("SmokeAndMaterials/SovereignFaultbreaker") as Node2D
		var field := director.effect.get_node_or_null("SmokeAndMaterials/SovereignFaultbreaker/GroundWave/FractureField") as ColorRect
		var fragments := director.effect.get_node_or_null("SmokeAndMaterials/SovereignFaultbreaker/GroundWave/FacetedFragments") as Node2D
		check(is_instance_valid(node) and is_instance_valid(field) and is_instance_valid(fragments), "Dedicated Faultbreaker layers exist")
		check(not is_instance_valid(director.effect.get_node_or_null("LightAndFilaments/LibraryImpact")), "Old generic impact suppressed")
		if is_instance_valid(node) and is_instance_valid(field):
			var mat := field.material as ShaderMaterial
			var fps := float(director.spec.fps)
			director.sample(18.0 / fps)
			check(node.visible, "Charge enabled")
			director.sample(33.0 / fps)
			check(float(mat.get_shader_parameter("reach")) > 0.0 and float(mat.get_shader_parameter("reach")) < 1.0, "Wave travels")
			if is_instance_valid(fragments):
				var packet: PackedFloat32Array = fragments.get("_packet")
				check(packet.size() == 46 * 14, "Native fragment packet present")
				if packet.size() == 46 * 14:
					check(packet[18 * 14 + 5] == 0.0, "Target fragments do not precede impact")
			check(is_zero_approx(float(mat.get_shader_parameter("impact"))), "No impact before contact")
			director.sample(38.0 / fps)
			check(float(mat.get_shader_parameter("impact")) > 0.0, "Impact aligns with authored contact")
			check(director.effect.commands.is_empty(), "Legacy composer suppressed")
			director.effect.effects_enabled = false
			director.sample(38.0 / fps)
			check(not node.visible, "Effects toggle hides dedicated node")
			var ref := weakref(node)
			director.free()
			check(ref.get_ref() == null, "Node freed with director")
		else:
			director.free()
		slot.free()
	print("Faultbreaker smoke failures: ", failures)
	quit(1 if failures else 0)
