extends SceneTree
## Manual Godot smoke test; does not apply damage.
var failures := 0
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	check(ClassDB.class_exists("NemsisSovereignAetherfall"), "Rebuild native library")
	if not ClassDB.class_exists("NemsisSovereignAetherfall"):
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
		if not director.start(actor, slot, ground + Vector2(0, -100), "attack_aether", ground):
			check(false, "Could not start Aetherfall")
			director.free()
			slot.free()
			continue
		director.set_process(false)
		var node := director.effect.get_node_or_null("SmokeAndMaterials/SovereignAetherfall") as Node2D
		var sword := director.effect.get_node_or_null("SmokeAndMaterials/SovereignAetherfall/SwordEnergy") as ColorRect
		var landing := director.effect.get_node_or_null("SmokeAndMaterials/SovereignAetherfall/Landing") as ColorRect
		check(is_instance_valid(node) and is_instance_valid(sword) and is_instance_valid(landing), "Dedicated Aetherfall layers exist")
		check(not is_instance_valid(director.effect.get_node_or_null("LightAndFilaments/LibraryImpact")), "Old generic impact suppressed")
		if is_instance_valid(node) and is_instance_valid(sword) and is_instance_valid(landing):
			var fps := float(director.spec.fps)
			director.sample(27.0 / fps)
			check(node.visible and sword.visible and not landing.visible, "Flight visible before landing")
			director.sample(38.0 / fps)
			check(landing.visible, "Landing appears at contact")
			check(float((landing.material as ShaderMaterial).get_shader_parameter("strength")) > 0.0, "Landing phase is active")
			check(director.effect.commands.is_empty(), "Legacy composer suppressed")
			director.effect.effects_enabled = false
			director.sample(38.0 / fps)
			check(not node.visible, "Effects toggle hides node")
			var ref := weakref(node)
			director.free()
			check(ref.get_ref() == null, "Effect freed with director")
		else:
			director.free()
		slot.free()
	print("Aetherfall smoke failures: ", failures)
	quit(1 if failures else 0)
