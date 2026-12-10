extends SceneTree
## Real skeleton/roster/normal-arena integration. Not graphical-quality signoff.
var failures: int = 0
var assertions: int = 0
var impact_count: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	assertions += 1
	if ok: print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _run() -> void:
	var actor := CombatSpriteAnimator.new()
	root.add_child(actor)
	actor.set_process(false)
	var visual: Dictionary = MutantVisuals.definition("CrystallineSovereign")
	actor.configure_rig(visual["rig"], visual["motion"])
	actor.rig.auto_flex = false
	actor.rig.get("_rng").seed = 63011
	actor.impact_reached.connect(func(_key: String) -> void: impact_count += 1)
	var clips: Dictionary = {}
	var last: String = ""
	var attached: bool = true
	var anchored: bool = true
	var completed: bool = true
	var repeats: bool = false
	for i in range(24):
		actor.rig.play("idle", true, 0)
		actor.current_state = "idle"
		var foot: Vector2 = (actor.rig.bones["boot_l"] as Bone2D).global_position
		actor.play_animation("flex")
		var clip: String = actor.rig.personality_motion
		clips[clip] = true
		repeats = repeats or clip == last
		last = clip
		actor._process(1.2)
		check(actor.current_state == "flex" and actor.rig.player.current_animation == clip, "public flex state drives the selected personality clip #%d" % i)
		anchored = anchored and foot.is_equal_approx((actor.rig.bones["boot_l"] as Bone2D).global_position)
		for name in actor.rig.art:
			var sprite: Sprite2D = actor.rig.art[name]
			attached = attached and sprite.global_transform.is_equal_approx((actor.rig.bones[name] as Bone2D).global_transform)
		actor._process(2)
		completed = completed and actor.current_state == "idle"
	check(clips.size() == 3 and not repeats, "random regal personality covers three clips without consecutive repetition")
	check(attached and anchored, "taunts keep all painted parts attached, sword held and feet anchored")
	check(completed and impact_count == 0, "every taunt returns to idle and emits no attack contact")
	actor.rig.auto_flex = true
	actor.rig.set("_idle_remaining", 0.001)
	actor._process(0.01)
	check(actor.current_state == "flex", "idle countdown automatically starts a random dragon personality")
	actor.play_attack_presentation("attack_prism")
	actor._process(0.02)
	check(actor.current_state == "attack" and actor.rig.state == "attack_prism", "normal attack immediately interrupts the taunt")
	actor.play_animation("hurt")
	check(actor.rig.state == "hurt", "taking damage immediately interrupts personality/attack")
	actor.play_animation("defeat")
	actor._process(5)
	actor.play_animation("flex")
	check(actor.current_state == "die" and actor.rig.state == "defeat", "defeated dragon never restarts personality")
	actor.queue_free()

	var gm: Node = root.get_node("GameManager")
	var settings: Node = root.get_node("SettingsManager")
	var original_owned: Array = gm.get("owned_mutants").duplicate(true)
	var original_squad: Array[String] = ArenaSquad._uids.duplicate()
	var original_auto: bool = settings.get("auto_battle")
	settings.set("auto_battle", false)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Data/mutants.json"))
	var owned: Array = []
	for id in ["mutant_063", "mutant_011", "mutant_085", "mutant_011"]:
		for entry in data["mutants"]:
			if entry["id"] == id:
				var instance: Dictionary = entry.duplicate(true)
				instance["uid"] = "test-owned-%d" % owned.size()
				# Strong auto-draft competitor proves the chosen mutants aren't
				# accidentally included only because they sorted first.
				if owned.size() == 2:
					instance["tier"] = 2
					instance["level"] = 50
				owned.append(instance)
				break
	gm.set("owned_mutants", owned)
	ArenaSquad._uids.clear()
	var gold: int = gm.get("current_gold")
	var gems: int = gm.get("premium_gems")
	var wins: int = gm.get("arena_wins")
	check(not ArenaSquad.toggle("not-owned", owned) and not ArenaSquad.toggle("", owned), "squad accepts owned instance UIDs only")
	check(ArenaSquad.toggle("test-owned-1", owned) and ArenaSquad.toggle("test-owned-3", owned), "two owned copies of one template remain independently selectable")
	check(ArenaSquad.toggle("test-owned-0", owned) and not ArenaSquad.toggle("test-owned-2", owned), "normal arena squad has a hard three-member capacity")
	var fewer: Array = owned.slice(0, 2)
	check(ArenaSquad.selected(fewer) == ["test-owned-1", "test-owned-0"], "consumed/removed instance UIDs are pruned without selecting another copy")
	ArenaSquad._uids.clear()
	var selector: Node = (load("res://Scenes/UI/SquadSelectUI.tscn") as PackedScene).instantiate()
	root.add_child(selector)
	selector.call("_toggle", "test-owned-0")
	selector.call("_toggle", "test-owned-1")
	check(selector.draft == ["test-owned-0", "test-owned-1"], "actual pre-battle controls select Dragon then Cheester for a normal player team")
	check(selector.start_button.disabled and ArenaSquad._uids.is_empty(), "two-member draft cannot start and does not commit preferences yet")
	selector.call("_auto_fill")
	var selected_squad: Array[Dictionary] = []
	selector.confirmed.connect(func(squad: Array[Dictionary]) -> void: selected_squad.append_array(squad))
	selector.call("_start")
	check(selected_squad.size() == 3 and selected_squad[0]["id"] == "mutant_063" and selected_squad[1]["id"] == "mutant_011", "Start confirms exact owned copies in chosen formation order")
	check(gm.get("owned_mutants") == owned and gm.get("current_gold") == gold and gm.get("premium_gems") == gems and gm.get("arena_wins") == wins, "selection changes no ownership, stats, currency or league wins")
	await process_frame

	var arena: Node = (load("res://Scenes/combat_scene.tscn") as PackedScene).instantiate()
	arena.call("configure_player_squad", selected_squad)
	root.add_child(arena)
	var tm: Node = arena.get("turn_manager")
	var players: Array = tm.get("player_team")
	var enemies: Array = tm.get("enemy_team")
	check(players.size() == 3 and enemies.size() == 3 and not arena.get("is_replay_battle"), "selected squad enters the existing normal 3v3 arena, not a fixed duel/replay")
	check(players[0].mutant_id == "mutant_063" and players[1].mutant_id == "mutant_011" and players[2].mutant_id == "mutant_085", "explicit owned choices keep formation order; remaining slot uses existing auto-draft")
	var animators: Array = arena.get("player_animators")
	check(animators[0].sheet_prefix == "CrystallineSovereign" and animators[1].sheet_prefix == "Cheester" and animators[0].texture == null and animators[1].texture == null, "normal battle resolves both named skeletal actors, not sheets or stand-ins")
	# Check real scene nodes in the shared 1280x720 stage coordinate space.
	var floor_sprite: Sprite2D = arena.get("arena_floor_sprite")
	var grounded: bool = true
	var overlay_compact: bool = true
	for anim in animators + arena.get("enemy_animators"):
		var feet: Vector2 = anim.get_parent().position
		var tex_point: Vector2 = (feet - floor_sprite.position) / floor_sprite.scale + Vector2(floor_sprite.texture.get_size()) * 0.5
		# Conservative ellipse inside the visible TOP surface (not its front wall).
		var normalized: Vector2 = (tex_point - Vector2(910, 390)) / Vector2(780, 165)
		grounded = grounded and normalized.length_squared() < 0.9
		var overlay: PanelContainer = anim.get_parent().get_node("FloatingHPAnchor/FloatingBarPanel")
		overlay_compact = overlay_compact and overlay.custom_minimum_size.x <= 92
	check(grounded, "all six feet are on the stone top plane with margin inside the rim")
	check(overlay_compact, "all six overhead meters stay compact; full identity/stats remain in side cards")
	await process_frame
	await process_frame
	var cards_clear: bool = true
	for anim in animators + arena.get("enemy_animators"):
		var side_x: float = anim.get_parent().global_position.x
		var body_edge: float = side_x - 89 if side_x < 640 else side_x + 89
		var side_card: Control = arena.get("_side_card_panels")[0 if side_x < 640 else 3]["panel"]
		var card_rect: Rect2 = side_card.get_global_rect()
		cards_clear = cards_clear and (body_edge > card_rect.end.x if side_x < 640 else body_edge < card_rect.position.x)
	check(cards_clear, "all six standing silhouettes have horizontal clearance from the native side HUD")
	var banner: PanelContainer = arena.get("_ui_root").get_node("TurnOrderCenter/LeagueBanner")
	check((banner.get_theme_stylebox("panel") as StyleBoxTexture).texture != null, "league plaque uses a live native label over the reference-derived blank frame")
	var referee: Sprite2D = arena.get("referee_sprite")
	check(referee.position.y > 190 and referee.position.y < 230 and referee.z_index < 0, "referee sits below the turn strip and behind the combatants")
	check(arena.get("stadium_light_left").energy <= 0.30 and arena.get("stadium_light_right").energy <= 0.30, "stadium lighting starts restrained instead of bleaching fighters")
	var controller: Node = arena.get("visual_controller")
	check(MutantMoves.for_fighter(players[0]).size() == 4 and MutantMoves.for_fighter(players[1]).size() == 2, "selected playable actors retain their own four/two gene attacks")
	# Wait for the real VS intro, then drive actual manual Strike controls.
	for i in range(300):
		if tm.get("combat_active"): break
		await process_frame
	check(tm.get("combat_active"), "normal VS intro starts the selected team's battle")
	arena.set("is_auto_battle", false)
	arena.call("_on_speed_toggle_pressed")
	for player_index in range(2):
		var fighter: CharacterStats = players[player_index]
		var other: CharacterStats = players[1 - player_index]
		for move in MutantMoves.for_fighter(fighter):
			# Fixture sets whose manual turn it is, not new gameplay logic.
			var queue: Array[CharacterStats] = [fighter, other]
			tm.set("turn_queue", queue)
			var defender: CharacterStats = enemies[0]
			defender.current_health = defender.max_health
			arena.set("current_target", defender)
			arena.set("_is_animating_turn", false)
			arena.set("_presentation_busy", false)
			controller.call("select_gene_move", fighter, str(move["id"]))
			var old_hp: int = defender.current_health
			var old_mana: int = fighter.current_mana
			arena.call("_on_attack_button_pressed")
			var seen: bool = false
			var vfx_seen: bool = false
			for frame in range(420):
				for child in controller.get_children():
					if child is AttackDirector:
						seen = seen or child.motion == str(move["animation"])
						vfx_seen = vfx_seen or (is_instance_valid(child.effect) and not child.effect.commands.is_empty())
				if not arena.get("_presentation_busy") and not arena.get("_is_animating_turn"): break
				await process_frame
			check(seen and vfx_seen and not arena.get("_presentation_busy"), "actual manual Strike completes selected skeleton/delivery/VFX: " + str(move["animation"]))
			check(defender.current_health < old_hp and fighter.current_mana == mini(100, old_mana + 25), "real damage and unchanged basic mana rules execute: " + str(move["animation"]))
	tm.set("combat_active", false)
	arena.queue_free()
	await process_frame
	gm.set("owned_mutants", original_owned)
	ArenaSquad._uids = original_squad
	settings.set("auto_battle", original_auto)
	print("PLAYABLE MUTANT TESTS: %s (%d assertions, %d failures)" % ["PASS" if failures == 0 else "FAIL", assertions, failures])
	quit(0 if failures == 0 else 1)
