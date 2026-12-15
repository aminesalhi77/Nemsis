extends SceneTree
## Optional Godot smoke test; tests animation clocks only, never combat or saves.
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func _run() -> void:
	var cases := [
		{"id":"CrystallineSovereign", "motion":"attack_prism", "phases":{"melee":1}},
		{"id":"Aqua", "motion":"attack_aqua", "phases":{"projectile":1, "impact":1, "area":1}},
		{"id":"CrowReactor", "motion":"attack_mecha", "phases":{"projectile":7}},
		{"id":"Gravebound", "motion":"attack_umbra", "phases":{"projectile":9, "impact":9}},
	]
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
			var target := Vector2(200, 400) if flipped else Vector2(700, 400)
			var ground := target + Vector2(0, 120)
			var director := AttackDirector.new()
			root.add_child(director)
			if not director.start(actor, slot, target, str(item.motion), ground):
				check(false, "start " + str(item.id))
				director.free()
				slot.free()
				continue
			director.set_process(false)
			var effect: AttackVFX = director.effect
			var release: float = float(director.spec.release) / float(director.spec.fps)
			var contact: float = float(director.spec.impact) / float(director.spec.fps)
			for kind: String in item.phases:
				var node_path := ("SmokeAndMaterials/" if kind == "projectile" else "LightAndFilaments/") + "LibraryExtra" + kind.capitalize()
				var extra: Control = effect.get_node_or_null(node_path) as Control
				check(is_instance_valid(extra), "phase exists: " + node_path)
				if not is_instance_valid(extra):
					continue
				check(int(extra.get("style")) == int(item.phases[kind]), "phase style: " + node_path)
				var t: float = (release + contact) * 0.5 if kind == "projectile" else contact + 0.2
				director.sample(t)
				check(extra.visible, "phase visible: " + node_path)
				if kind == "area":
					check(extra.to_global(extra.pivot_offset).distance_to(ground) < 0.1, "ground aligned")
				var saved: float = float(extra.get("elapsed"))
				director.sample(0.0)
				director.sample(t)
				check(is_equal_approx(float(extra.get("elapsed")), saved), "deterministic seek")
				effect.effects_enabled = false
				director.sample(t)
				check(not extra.visible, "disabled extra phase")
				effect.effects_enabled = true
			var ref := weakref(effect)
			director.free()
			check(ref.get_ref() == null, "effect cleanup")
			slot.free()
	print("Additional phases smoke failures: ", failures)
	quit(1 if failures else 0)
