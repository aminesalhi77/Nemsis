extends SceneTree
## Optional Godot runtime smoke test. Does not touch saves or apply damage.
const Replacements = preload("res://Scripts/Mutants/CombatVFXReplacements.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _run() -> void:
	var cases := [
		{"id":"CrowReactor", "motion":"attack_mecha", "projectile":2, "impact":3, "area":7},
		{"id":"AbyssalDiver", "motion":"attack_aqua", "area":2},
	]
	check(not Replacements.for_motion("Gravebound", "attack_umbra").is_empty(), "Previous Gravebound mapping retained for backup")
	check(Replacements.for_motion("RiftBellower", "attack_terra").is_empty(), "Rift unchanged")
	check(Replacements.for_motion("SkeletonKing", "attack_terra").is_empty(), "Crownfall uses the composer, not the library area replacement")
	check(Replacements.for_motion("Aqua", "attack_other").is_empty(), "unknown motion unchanged")
	check(Replacements.for_motion("Aqua", "attack_aqua").is_empty(), "Tidal Surge uses the native sampler, not the library")
	check(Replacements.for_motion("Terra", "attack_terra").is_empty(), "Faultline Slam uses the native sampler, not the library")
	for item: Dictionary in cases:
		for flipped: bool in [false, true]:
			var slot := Node2D.new()
			root.add_child(slot)
			slot.position = Vector2(700, 520) if flipped else Vector2(200, 520)
			var actor := CombatSpriteAnimator.new()
			slot.add_child(actor)
			var definition: Dictionary = MutantVisuals.definition(str(item.id))
			actor.configure_rig(str(definition.rig), str(definition.motion))
			actor.scale = Vector2.ONE * actor.suggest_display_scale(180, 340)
			actor.flip_h = flipped
			var aim := Vector2(200, 400) if flipped else Vector2(700, 400)
			var ground := aim + Vector2(0, 120)
			var director := AttackDirector.new()
			root.add_child(director)
			if not director.start(actor, slot, aim, str(item.motion), ground):
				check(false, "start: " + str(item.id))
				director.free()
				slot.free()
				continue
			director.set_process(false)
			var fx: AttackVFX = director.effect
			var names := {"melee":"LightAndFilaments/LibraryMelee", "projectile":"SmokeAndMaterials/LibraryProjectile", "impact":"LightAndFilaments/LibraryImpact", "area":"LightAndFilaments/LibraryArea"}
			var release: float = float(director.spec.release) / float(director.spec.fps)
			var contact: float = float(director.spec.impact) / float(director.spec.fps)
			for key in names:
				var child: Control = fx.get_node_or_null(names[key]) as Control
				check(is_instance_valid(child) == item.has(key), "replacement only: " + str(item.id) + " " + key)
				if not is_instance_valid(child):
					continue
				check(int(child.get("style")) == int(item[key]), "style: " + str(item.id) + " " + key)
				var at: float = (release + contact) * 0.5 if key == "projectile" else contact + 0.01
				director.sample(at)
				check(child.visible and fx.commands.is_empty(), "visible without old composer: " + str(item.id) + " " + key)
				if key == "area":
					check(child.to_global(child.pivot_offset).distance_to(ground) < 0.1, "area ground anchor: " + str(item.id))
				fx.effects_enabled = false
				director.sample(at)
				check(not child.visible, "effects off: " + str(item.id))
				fx.effects_enabled = true
			director.free()
			slot.free()
	print("Replacement VFX smoke test failures: ", failures)
	quit(1 if failures else 0)
