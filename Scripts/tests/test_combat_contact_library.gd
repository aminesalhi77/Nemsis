extends SceneTree
## Optional Godot smoke test: timing, mirrored anchors, toggling and cleanup.
## No battle, rewards, save mutation or graphical-quality assertion.
const Melee = preload("res://Scripts/Mutants/CombatMeleeMapping.gd")
const Area = preload("res://Scripts/Mutants/CombatAreaMapping.gd")
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	check(Melee.style_for({"delivery": "ranged", "vfx_style": "cheester_reactor_knuckle"}, "Cheester") == -1, "ranged must not acquire melee accents")
	check(Area.style_for({"delivery": "ground_wave", "vfx_style": "rift_fault_chime"}, "RiftBellower") == -1, "Rift Bellower remains unchanged")
	check(Melee.style_for({"delivery": "melee", "vfx_style": "mecha_reactor_breaker"}, "Mecha") == -1, "Reactor Breaker contact is native-only")
	check(Area.style_for({"delivery": "ranged", "vfx_style": "umbra_abyssal_maw"}, "Umbra") == -1, "Abyssal Maw is native-only")
	for item: Dictionary in [
		{"name": "claw_rake", "style": 0}, {"name": "cross_cut", "style": 2},
		{"name": "piercing_thrust", "style": 3}, {"name": "weapon_sweep", "style": 8},
	]:
		check(Melee.style_for({"delivery": "melee", "library_melee": item.name}, "Other") == item.style, "explicit future melee")
		check(Melee.style_for({"delivery": "ranged", "library_melee": item.name}, "Other") == -1, "no ranged melee")
		check(Melee.style_for({"delivery": "melee", "library_melee": item.name}, "RiftBellower") == -1, "rift unchanged")
	check(Melee.style_for({"delivery": "ground_wave", "library_melee": "ground_stomp"}, "Other") == 5, "ground stomp explicit")
	for item: Dictionary in [
		{"name": "flame_wave", "style": 0}, {"name": "ice_field", "style": 2},
		{"name": "lightning_storm", "style": 3}, {"name": "mecha_salvo", "style": 7},
	]:
		check(Area.style_for({"delivery": "ground_wave", "library_area": item.name}, "Other") == item.style, "explicit future area")
		check(Area.style_for({"delivery": "ranged", "library_area": item.name}, "Other") == -1, "no fake ground on ranged")
		check(Area.style_for({"delivery": "ground_wave", "library_area": item.name}, "RiftBellower") == -1, "rift area unchanged")
	var cases: Array[Dictionary] = [
		{"identity": "Cheester", "motion": "attack_mecha", "child": "LibraryMelee"},
		{"identity": "Cheester", "motion": "attack_terra", "child": "LibraryMelee"},
		{"identity": "SkeletonKing", "motion": "attack_mecha", "child": "LibraryMelee"},
		{"identity": "DreadCavalier", "motion": "attack_aether", "child": "LibraryMelee"},
		{"identity": "EmberSerpent", "motion": "attack_terra", "child": "LibraryArea"},
		{"identity": "AbyssalDiver", "motion": "attack_mecha", "child": "LibraryMelee"},
		{"identity": "CrystallineSovereign", "motion": "attack_aether", "child": "LibraryMelee"},
		{"identity": "WolfskinWarden", "motion": "attack_terra", "child": "LibraryMelee"},
		{"identity": "WolfskinWarden", "motion": "attack_aether", "child": "LibraryMelee"},
		{"identity": "Prism", "motion": "attack_prism", "child": "LibraryArea"},
		{"identity": "CrystallineSovereign", "motion": "attack_aether", "child": "LibraryArea"},
		{"identity": "Gravebound", "motion": "attack_terra", "child": "LibraryArea"},
		{"identity": "Cheester", "motion": "attack_terra", "child": "LibraryArea"},
		{"identity": "CrystallineSovereign", "motion": "attack_terra", "child": "LibraryArea"},
	]
	for item: Dictionary in cases:
		for flipped: bool in [false, true]:
			var actor_slot := Node2D.new()
			root.add_child(actor_slot)
			actor_slot.position = Vector2(700, 520) if flipped else Vector2(200, 520)
			var actor := CombatSpriteAnimator.new()
			actor_slot.add_child(actor)
			var definition: Dictionary = MutantVisuals.definition(str(item.identity))
			actor.configure_rig(str(definition["rig"]), str(definition["motion"]))
			actor.scale = Vector2.ONE * actor.suggest_display_scale(180, 340)
			actor.flip_h = flipped
			var target := Vector2(200, 400) if flipped else Vector2(700, 400)
			var director := AttackDirector.new()
			root.add_child(director)
			if not director.start(actor, actor_slot, target, str(item.motion)):
				check(false, "attack could not start: " + str(item))
				director.free()
				actor_slot.free()
				continue
			director.set_process(false)
			var effect: AttackVFX = director.effect
			var fx: Control = effect.get_node_or_null("LightAndFilaments/" + str(item.child)) as Control
			check(is_instance_valid(fx), "mapped contact child: " + str(item))
			if is_instance_valid(fx):
				var contact: float = float(director.spec["impact"]) / float(director.spec["fps"])
				director.sample(contact - 0.001)
				check(not fx.visible, "no target accent before contact: " + str(item))
				director.sample(contact + 0.001)
				check(fx.visible, "contact accent visible: " + str(item))
				var anchor_world: Vector2 = actor.global_position if str(item.identity) == "Cheester" and str(item.motion) == "attack_terra" and str(item.child) == "LibraryMelee" else target
				check(fx.to_global(fx.pivot_offset).distance_to(anchor_world) < 0.1, "anchor aligned on both sides: " + str(item))
				var phase: float = float(fx.get("elapsed"))
				director.sample(0.0)
				director.sample(contact + 0.001)
				check(is_equal_approx(phase, float(fx.get("elapsed"))), "scrubbing deterministic: " + str(item))
				effect.effects_enabled = false
				director.sample(contact + 0.001)
				check(not fx.visible, "VFX off hides accent: " + str(item))
				var ref: WeakRef = weakref(fx)
				director.free()
				check(ref.get_ref() == null, "accent freed: " + str(item))
			else:
				director.free()
			actor_slot.free()
	print("Combat contact smoke test failures: ", failures)
	quit(1 if failures else 0)
