extends SceneTree
## Actual Godot skeleton/director/controller tests, not a graphical-quality claim.
var failures: int = 0
var assertions: int = 0
var impacts: int = 0
var completions: int = 0
var battle_completed: bool = false
var battle_contacts: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	assertions += 1
	if ok:
		print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _actor(key: String, slot: Node2D) -> CombatSpriteAnimator:
	var actor := CombatSpriteAnimator.new()
	slot.add_child(actor)
	var visual: Dictionary = MutantVisuals.definition(key)
	actor.configure_rig(str(visual["rig"]), str(visual["motion"]))
	actor.scale = Vector2.ONE * actor.suggest_display_scale(180, 340)
	actor.set_process(false)
	actor.rig.auto_flex = false
	return actor

func _run() -> void:
	var left := Node2D.new()
	var right := Node2D.new()
	root.add_child(left)
	root.add_child(right)
	left.position = Vector2(280, 520)
	right.position = Vector2(850, 520)
	var actor: CombatSpriteAnimator = _actor("CrystallineSovereign", left)
	var target: CombatSpriteAnimator = _actor("Cheester", right)
	var director: AttackDirector
	for identity in ["CrystallineSovereign", "Cheester"]:
		var visual: Dictionary = MutantVisuals.definition(identity)
		actor.configure_rig(str(visual["rig"]), str(visual["motion"]))
		actor.rig.auto_flex = false
		actor.scale = Vector2.ONE * actor.suggest_display_scale(180, 340)
		var fighter := CharacterStats.new(identity, 500, 50, 20, 30, CharacterStats.Element.PRISM, "mutant_063" if identity == "CrystallineSovereign" else "mutant_011")
		var moves: Array[Dictionary] = MutantMoves.for_fighter(fighter)
		check(moves.size() == (4 if identity == "CrystallineSovereign" else 2), "all approved moves are explicit choices: " + identity)
		for move in moves:
			var key: String = str(move["animation"])
			var spec: Dictionary = actor.rig.motions[key]
			var contact: float = float(spec["impact"]) / 24
			var home: Vector2 = left.global_position
			var goal: Vector2 = MoveChoreography.aim_point(actor, target, key)
			director = AttackDirector.new()
			root.add_child(director)
			check(director.start(actor, left, goal, key), "shared battle/studio director starts " + key)
			director.set_process(false)
			check(not actor.is_processing(), "director owns the sole source animation clock: " + key)
			# Query the actual Animation interpolation, then compare to posed bone.
			var socket: String = str(spec["socket"])
			var tip := Vector2(float(spec["tip"][0]), float(spec["tip"][1]))
			var sampler_matches: bool = true
			for frame in [0.0, 8.3, 17.6, float(spec["impact"]), float(spec["frames"])]:
				director.sample(frame / 24)
				var bone: Bone2D = actor.rig.bones[socket]
				var actual: Vector2 = actor.rig.to_local(bone.to_global(tip))
				var sampled: Vector2 = actor.rig.socket_at(key, frame / 24, socket, tip)
				if actual.distance_to(sampled) >= 0.02:
					print("SOCKET MISMATCH ",key," ",frame," ",actual," vs ",sampled," distance ",actual.distance_to(sampled))
				sampler_matches = sampler_matches and actual.distance_to(sampled) < 0.02
			check(sampler_matches, "stateless weapon/socket sampler matches live skeleton: " + key)
			director.sample(contact)
			var at_contact: Vector2 = actor.rig.to_global(actor.rig.socket_at(key, contact, socket, tip))
			if spec["delivery"] in ["melee", "leap"]:
				check(at_contact.distance_to(goal) < 0.03, "physical contact socket reaches target at impact: " + key)
			else:
				check(left.global_position.is_equal_approx(home), "ranged/ground attack does not walk up to punch: " + key)
			if spec["delivery"] == "leap":
				director.sample(float(spec["apex"]) / 24)
				check(left.global_position.y < home.y - actor.get_world_visual_height() * 0.6, "Aether move has real aerial travel")
			if spec["delivery"] == "melee":
				check(absf(left.global_position.y - right.global_position.y) < 0.01, "melee contact keeps feet on the destination floor: " + key)
			if key == "attack_umbra":
				check(actor.rig.bones.has("jaw") and absf((actor.rig.bones["jaw"] as Bone2D).rotation) > 0.3, "Voidflame opens the articulated lower jaw")
			# Absolute scrubbing must include body, delivery and VFX clock.
			director.sample(contact - 0.08)
			var first_root: Vector2 = left.global_position
			var first_tip: Vector2 = actor.rig.to_global(actor.rig.socket_at(key, director.elapsed, socket, tip))
			director.sample(director.duration())
			director.sample(contact - 0.08)
			check(left.global_position.distance_to(first_root) < 0.01 and actor.rig.to_global(actor.rig.socket_at(key, director.elapsed, socket, tip)).distance_to(first_tip) < 0.01 and is_equal_approx(director.effect.time, director.elapsed), "backward scrub reproduces body, delivery and VFX: " + key)
			director.effect.effects_enabled = false
			director.sample(contact - 0.08)
			check(not director.effect.visible and left.global_position.distance_to(first_root) < 0.01, "VFX-off does not change motion: " + key)
			director.effect.effects_enabled = true
			director.sample(0)
			impacts = 0
			completions = 0
			director.contact_reached.connect(func() -> void: impacts += 1)
			director.completed.connect(func() -> void: completions += 1)
			actor.set_animation_speed(10)
			director._process(contact - 0.001)
			check(impacts == 0, "no premature target reaction: " + key)
			director._process(0)
			check(is_equal_approx(director.elapsed, contact - 0.001), "zero-delta hit-stop freezes body/delivery/effects: " + key)
			director._process(0.002)
			check(impacts == 1, "exactly one synchronized contact: " + key)
			director._process(10)
			director._process(10)
			check(impacts == 1 and completions == 1 and director.done and left.global_position.is_equal_approx(home), "one completion, held recovery and exact home restoration: " + key)
			director.free()
			# Mirrored enemy-side sampling and 2x speed.
			actor.flip_h = true
			director = AttackDirector.new()
			root.add_child(director)
			director.start(actor, left, Vector2(40, goal.y), key)
			director.set_process(false)
			actor.set_animation_speed(20)
			director._process(contact / 2 + 0.001)
			check(director.contact_sent, "2x mirrored attack reaches same authored contact: " + key)
			director.sample(contact)
			if spec["delivery"] in ["melee", "leap"]:
				at_contact = actor.rig.to_global(actor.rig.socket_at(key, contact, socket, tip))
				check(at_contact.distance_to(Vector2(40, goal.y)) < 0.03, "mirrored physical socket still aligns: " + key)
			director.finish()
			director.free()
			actor.flip_h = false
			actor.set_animation_speed(10)
	# Interrupt before contact: no orphan travel/FX and never revive defeated actor.
	director = AttackDirector.new()
	root.add_child(director)
	director.start(actor, left, right.global_position, "attack_mecha")
	director.set_process(false)
	director._process(0.3)
	actor.play_animation("defeat")
	director._process(0.1)
	check(director.cancelled and director.done and not director.contact_sent and actor.current_state == "die" and left.position.is_equal_approx(Vector2(280,520)), "defeat interruption cancels travel/effects without revive or late impact")
	director.free()
	actor.force_revive_for_new_match()
	# Exercise the actual CombatVisualController route, not just the director.
	var controller: Node = (load("res://Scripts/Managers/CombatVisualController.gd") as Script).new()
	root.add_child(controller)
	var attacker := CharacterStats.new("Cheester",500,50,20,30,CharacterStats.Element.MECHA,"mutant_011")
	var defender := CharacterStats.new("Target",500,50,20,30)
	controller.get("_sprite_map")[attacker] = actor
	controller.get("_sprite_map")[defender] = target
	controller.get("_root_map")[attacker] = left
	controller.get("_home_map")[attacker] = left.position
	check(controller.call("select_gene_move", attacker, "rindquake"), "battle accepts explicit Cheester Terra choice")
	check(not controller.call("select_gene_move", attacker, "prismatic_cleave"), "battle rejects another mutant's move")
	check(controller.call("current_gene_move", attacker)["animation"] == "attack_terra", "selected gene routes to matching authored attack")
	controller.call("set_combat_speed_scale",4)
	actor.set_animation_speed(40)
	_start_battle(controller,attacker,defender)
	var started: int = Time.get_ticks_msec()
	while not battle_completed and Time.get_ticks_msec() - started < 6000:
		await process_frame
	check(battle_completed and battle_contacts == 1, "actual battle choreography invokes impact callback once and returns")
	check(attacker.current_health == 500 and defender.current_health == 500 and attacker.current_mana == 0, "presentation does not mutate HP, mana or damage rules")
	check(left.position.is_equal_approx(Vector2(280,520)), "battle director leaves source at exact slot home")
	# Exercise real F6 scenes/buttons, scrub controls and target reactions too.
	for studio_path in ["res://Scenes/Dev/SovereignStudio.tscn", "res://Scenes/Dev/CheesterStudio.tscn"]:
		var studio: Node = (load(studio_path) as PackedScene).instantiate()
		root.add_child(studio)
		await process_frame
		var studio_actor: CombatSpriteAnimator = studio.get("actor")
		var study_keys: Array = studio_actor.rig.motions.keys()
		for key in study_keys:
			if not str(key).begins_with("attack_"):continue
			studio.call("_play",key)
			var preview: AttackDirector = studio.get("director")
			preview.set_process(false)
			preview.sample(float(preview.spec["impact"])/24)
			studio.call("_process",0)
			var rehearsal_target: CombatSpriteAnimator = studio.get("opponent")
			check(rehearsal_target.rig.state == "hurt", "real studio opponent reacts at contact: " + str(key))
			var before_step: float = preview.elapsed
			studio.call("_step")
			check(is_equal_approx(preview.elapsed,before_step+1.0/24) and not preview.running,"studio single-frame step advances the shared clock: " + str(key))
			studio.call("_set_paused",false)
			preview._process(preview.duration())
			check(preview.done and studio_actor.current_state == "idle", "studio recovers after reviewed attack: " + str(key))
		studio.queue_free()
		await process_frame
	controller.queue_free()
	left.queue_free()
	right.queue_free()
	await process_frame
	print("AUTHORED ATTACK TESTS: %s (%d assertions, %d failures)" % ["PASS" if failures == 0 else "FAIL", assertions, failures])
	quit(0 if failures == 0 else 1)

func _start_battle(controller: Node, attacker: CharacterStats, defender: CharacterStats) -> void:
	await controller.call("play_attack_sequence", attacker, defender, 42, 1.0, false, func() -> void: battle_contacts += 1)
	battle_completed = true
