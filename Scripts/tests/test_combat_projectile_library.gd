extends SceneTree
## Godot-side smoke test for timing, mirrored geometry, deterministic sampling,
## visual toggle and cleanup. It does not run combat damage or save a game.
const Mapping = preload("res://Scripts/Mutants/CombatProjectileMapping.gd")
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	check(Mapping.travel_progress({"release": 3, "impact": 3, "fps": 24}, 1.0) < 0.0, "zero delivery interval disabled")
	check(Mapping.style_for({"delivery": "melee", "vfx_style": "pyro_cinder_cast"}, "Pyro") == -1, "melee not given projectile")
	check(Mapping.style_for({"delivery": "ranged", "vfx_style": "pyro_cinder_cast"}, "Pyro") == -1, "Cinder Cast uses the native sampler, not the library")
	check(Mapping.style_for({"delivery": "ranged", "vfx_style": "aether_celestial_gale"}, "Aether") == -1, "Celestial Gale uses the native sampler, not the library")
	check(Mapping.style_for({"delivery": "ranged", "vfx_style": "umbra_abyssal_maw"}, "Umbra") == -1, "Abyssal Maw uses the native sampler, not the library")
	check(Mapping.style_for({"delivery": "ranged", "vfx_style": "rift_resonant_rift"}, "RiftBellower") == -1, "rift attack unchanged")
	for example: Dictionary in [
		{"style": "ranged_ice", "expected": 3},
		{"style": "ranged_lightning", "expected": 2},
		{"style": "ranged_earth", "expected": 4},
	]:
		var ranged := {"delivery": "ranged", "vfx_style": example.style}
		check(Mapping.style_for(ranged, "Other") == example.expected, "explicit generic ranged style accepted")
		check(Mapping.style_for(ranged, "RiftBellower") == -1, "explicit styles do not affect Rift Bellower")
		ranged.delivery = "ground_wave"
		check(Mapping.style_for(ranged, "Other") == -1, "ground waves do not become projectiles")
	check(Mapping.style_for({"delivery": "ranged", "library_projectile": "mecha_plasma"}, "Other") == 7, "explicit mecha plasma")
	check(Mapping.style_for({"delivery": "ground_wave", "library_projectile": "mecha_plasma"}, "Other") == -1, "plasma not added to ground waves")
	check(Mapping.style_for({"delivery": "ranged", "library_projectile": "mecha_plasma"}, "RiftBellower") == -1, "rift plasma excluded")
	var cases := {"Prism": "attack_prism", "CrowReactor": "attack_mecha"}
	for identity: String in cases:
		for flipped: bool in [false, true]:
			var slot := Node2D.new()
			root.add_child(slot)
			slot.position = Vector2(700, 520) if flipped else Vector2(200, 520)
			var actor := CombatSpriteAnimator.new()
			slot.add_child(actor)
			var definition: Dictionary = MutantVisuals.definition(identity)
			actor.configure_rig(str(definition["rig"]), str(definition["motion"]))
			actor.scale = Vector2.ONE * actor.suggest_display_scale(180, 340)
			actor.flip_h = flipped
			var target := Vector2(200, 400) if flipped else Vector2(700, 400)
			var director := AttackDirector.new()
			root.add_child(director)
			if not director.start(actor, slot, target, str(cases[identity])):
				check(false, "attack could not start " + identity)
				director.free()
				slot.free()
				continue
			director.set_process(false)
			var spec: Dictionary = director.spec
			var release: float = float(spec["release"]) / float(spec["fps"])
			var contact: float = float(spec["impact"]) / float(spec["fps"])
			var effect: AttackVFX = director.effect
			var projectile: Control = effect.get_node_or_null("SmokeAndMaterials/LibraryProjectile") as Control
			check(is_instance_valid(projectile), "mapped projectile exists " + identity)
			if is_instance_valid(projectile):
				director.sample(release - 0.001)
				check(not projectile.visible, "hidden before release " + identity)
				var midpoint: float = (release + contact) * 0.5
				director.sample(midpoint)
				check(projectile.visible, "visible during delivery " + identity)
				var end_local: Vector2 = projectile.size * Vector2(0.85, 0.53)
				check(projectile.to_global(end_local).distance_to(target) < 0.1, "delivery endpoint targets defender " + identity)
				var origin: Vector2 = projectile.to_global(projectile.size * Vector2(0.15, 0.53))
				var phase: float = float(projectile.get("elapsed"))
				director.sample(contact)
				check(not projectile.visible, "hidden at contact " + identity)
				director.sample(midpoint)
				check(is_equal_approx(phase, float(projectile.get("elapsed"))) and origin.is_equal_approx(projectile.to_global(projectile.size * Vector2(0.15, 0.53))), "scrub is deterministic " + identity)
				effect.effects_enabled = false
				director.sample(midpoint)
				check(not projectile.visible, "VFX toggle hides projectile " + identity)
				var ref: WeakRef = weakref(projectile)
				director.free()
				check(ref.get_ref() == null, "projectile freed with director " + identity)
			else:
				director.free()
			slot.free()
	print("Combat projectile smoke test failures: ", failures)
	quit(1 if failures else 0)
