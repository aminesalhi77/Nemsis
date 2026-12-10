extends SceneTree
## Runtime checks, not graphical approval. Run after Godot imports the assets.
var failures: int = 0
var impacts: int = 0
var finishes: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _run() -> void:
	check(MutantVisuals.resolve("mutant_011") == "Cheester", "Cheester resolves by immutable catalog ID")
	check(MutantVisuals.resolve("mutant_063", "Cheester") == "CrystallineSovereign", "dragon ID overrides stale prototype prefix")
	check(MutantVisuals.resolve("mutant_085", "Cheester") == "Unrigged", "other IDs never impersonate Cheester")
	check(MutantVisuals.resolve("hybrid_11", "CrystallineSovereign") == "Unrigged", "hybrids do not inherit named parent appearance")
	check(MutantVisuals.resolve("", "", "[BOSS] Crystalline Sovereign") == "CrystallineSovereign", "legacy no-ID boss name resolves")
	check(str(MutantVisuals.for_data({"id":"old", "template_id":"mutant_063"})["prefix"]) == "CrystallineSovereign", "saved template ID wins over instance ID")
	var controller: Script = load("res://Scripts/Managers/CombatVisualController.gd")
	var fighter := CharacterStats.new("Crystalline Sovereign", 214, 57, 37, 62, CharacterStats.Element.PRISM, "mutant_063")
	var entry: Dictionary = controller.load_mutant_sheet_set(fighter)
	check(entry["prefix"] == "CrystallineSovereign", "combat resolver selects dragon, not global prototype")
	check(CharacterStats.get_sheet_path_for_state("CrystallineSovereign").ends_with("Sovereign_Keyed.png"), "legacy static art API resolves own master")
	var actor := CombatSpriteAnimator.new()
	root.add_child(actor)
	actor.set_process(false)
	actor.configure_rig(str(entry["rig"]), str(entry["motion"]))
	actor.rig.auto_flex = false
	check(actor.rig.art.size() == 20 and actor.rig.bones.size() == 21, "dragon builds 20 textured parts and root")
	var loaded: bool = true
	for part in actor.rig.art.values():
		loaded = loaded and (part as Sprite2D).texture != null
	check(loaded, "every dragon part texture loads in engine")
	check((actor.rig.bones["sword"] as Bone2D).get_parent() == actor.rig.bones["hand_l"], "sword remains parented to gripping hand")
	check(actor.idle_sheet.resource_path.ends_with("Sovereign_Keyed.png") and actor.sheet_prefix == "CrystallineSovereign", "animator master and identity follow configured rig")
	actor.flip_h = false
	actor._process(0)
	check(actor.rig.scale.x == -1, "native-left dragon mirrors to player-facing right")
	actor.flip_h = true
	actor._process(0)
	check(actor.rig.scale.x == 1, "native-left dragon remains left on enemy side")
	var portrait: AtlasTexture = MutantVisuals.portrait("CrystallineSovereign")
	check(portrait.atlas == actor.idle_sheet and portrait.region.size.x == 430, "dragon portrait uses own master and crop")
	actor.impact_reached.connect(func(_state: String) -> void: impacts += 1)
	actor.animation_finished.connect(func(state: String) -> void:
		if state == "attack": finishes += 1
	)
	for key in ["attack_prism", "attack_umbra", "attack_aether", "attack_terra"]:
		actor.force_revive_for_new_match()
		actor.set_animation_speed(10)
		var before: int = impacts
		var ended: int = finishes
		check(actor.play_attack_presentation(key), "explicit authored study starts: " + key)
		var contact: float = actor.rig.impact_time()
		var spec: Dictionary = actor.rig.motions[key]
		check(is_equal_approx(contact, float(spec["impact"]) / float(spec["fps"])), "selected study supplies its own contact time: " + key)
		actor._process(contact - 0.001)
		check(impacts == before, "no early contact: " + key)
		actor._process(0.002)
		check(impacts == before + 1, "one contact at authored frame: " + key)
		actor._process(5)
		check(impacts == before + 1 and finishes == ended + 1 and actor.current_state == "idle", "study recovers and emits once: " + key)
		actor.set_animation_speed(20)
		actor.play_attack_presentation(key)
		check(is_equal_approx(actor.get_impact_time(), contact / 2), "2x speed scales chosen study: " + key)
		actor._process(5)
	actor.force_revive_for_new_match()
	actor.set_animation_speed(10)
	actor.play_animation("flex")
	check(actor.rig.motions["flex"].get("personality", false), "dragon flex is authored personality, not Cheester's muscle pose")
	actor.play_animation("defeat")
	check(not actor.play_attack_presentation("attack_prism"), "defeat lock rejects study selection")
	actor._process(5)
	_check_pile(actor)
	var old: WeakRef = weakref(actor.rig)
	actor.configure_rig()
	check(old.get_ref() == null and actor.rig.art.size() == 18, "same animator destroys old rig and switches to Cheester")
	actor.rig.auto_flex = false
	check(not actor.has_state("attack_terra") and actor.sheet_prefix == "Cheester", "Cheester rebind does not advertise a missing gene study")
	actor.flip_h = false
	actor._process(0)
	check(actor.rig.scale.x == 1 and actor.idle_sheet.resource_path.ends_with("Cheester_Keyed.png"), "rebind resets facing and master to Cheester")
	actor.play_animation("defeat")
	actor._process(5)
	_check_pile(actor)
	var marker: Dictionary = MutantVisuals.definition("Unrigged")
	actor.configure_rig(str(marker["rig"]), str(marker["motion"]))
	actor.rig.auto_flex = false
	check(actor.rig.art.size() == 1 and actor.rig.defeat_debris == null, "switching from defeated named rig clears debris for placeholder")
	actor.play_animation("attack")
	actor._process(2)
	check(actor.current_state == "idle", "unconverted presentation still completes combat handshake")
	actor.queue_free()
	# Fresh isolated manager, not the autoload/save writer.
	var manager: Node = (load("res://GameManager.gd") as Script).new()
	manager.call("_load_static_data")
	var catalog: Dictionary = manager.get("mutant_catalog")
	check(catalog.has("mutant_011") and catalog["mutant_011"]["rarity"] == "Rare", "authoritative catalog contains Rare Cheester")
	for id in ["mutant_011", "mutant_063"]:
		var data: Dictionary = catalog[id]
		var genes: Array = data["genes"]
		var moves: Array = data["gene_attacks"]
		check(genes.size() == (2 if id == "mutant_011" else 4) and moves.size() == genes.size(), "one authored attack contract per approved gene: " + id)
		var matches_genes: bool = true
		for i in range(genes.size()):
			matches_genes = matches_genes and moves[i]["gene"] == genes[i] and genes[i] in ["Pyro", "Aqua", "Terra", "Aether", "Umbra", "Mecha", "Prism"]
		check(matches_genes, "attack metadata uses exactly its Nemsis gene: " + id)
	var saved: Dictionary = {"id":"mutant_011", "template_id":"mutant_011", "uid":"saved_42", "name":"Cheester", "rarity":"Epic", "level":23, "xp":734, "hp":999, "attack":81, "defense":67, "speed":31, "tier":1, "element":"Mecha"}
	var hybrid: Dictionary = {"id":"hybrid_7", "template_id":"hybrid_7", "uid":"hybrid_uid", "level":30, "xp":42, "hp":1234, "tier":2, "rarity":"Epic", "genes":["Aqua", "Pyro"]}
	manager.call("apply_loaded_save_data", {"owned_mutants":[saved, hybrid], "current_gold":1234, "premium_gems":17, "buildings_placed":[{"id":"keep", "grid_pos":[3,4]}]})
	var owned: Array = manager.get("owned_mutants")
	var migrated: Dictionary = owned[0]
	var preserved: bool = true
	for key in ["id", "template_id", "uid", "level", "xp", "hp", "attack", "defense", "speed", "tier", "element"]:
		preserved = preserved and migrated[key] == saved[key]
	check(preserved, "save load preserves UID, level, XP, trained stats, primary element and tier")
	check(migrated["rarity"] == "Rare" and migrated["genes"] == ["Mecha", "Terra"], "old Cheester save receives only approved identity metadata")
	check(owned[1]["uid"] == hybrid["uid"] and owned[1]["hp"] == 1234 and owned[1]["genes"] == hybrid["genes"], "hybrid progression/genes remain unchanged")
	check(manager.get("current_gold") == 1234 and manager.get("premium_gems") == 17 and manager.get("saved_buildings_snapshot")[0]["grid_pos"] == [3,4], "save currency and building positions preserved")
	var once: Dictionary = migrated.duplicate(true)
	manager.call("_sync_reviewed_identity", migrated, "mutant_011")
	check(migrated == once, "metadata migration is idempotent")
	var roster: Node = (load("res://Scenes/UI/RosterUI.gd") as Script).new()
	var cheese_portrait: AtlasTexture = roster.call("_get_cropped_mutant_avatar", catalog["mutant_011"])
	var dragon_portrait: AtlasTexture = roster.call("_get_cropped_mutant_avatar", catalog["mutant_063"])
	check(cheese_portrait.atlas != dragon_portrait.atlas, "actual roster avatar cache separates named identities")
	roster.free()
	var detail: Node = (load("res://Scenes/UI/MutantDetailUI.gd") as Script).new()
	root.add_child(detail)
	detail.call("show_mutant_detail", catalog["mutant_063"])
	var detail_actor: CombatSpriteAnimator = detail.get("anim_sprite")
	check(detail_actor.rig.art.size() == 20 and (detail.get("subtitle_label") as Label).text.contains("Prism + Umbra + Aether + Terra"), "detail modal binds dragon rig and displays all authored genes")
	detail.call("show_mutant_detail", catalog["mutant_011"])
	check(detail_actor.rig.art.size() == 18 and detail_actor.idle_sheet.resource_path.ends_with("Cheester_Keyed.png"), "same open detail modal rebinds to Cheester without stale dragon art")
	check((detail.get("evolve_btn") as Button).disabled, "evolve remains a disabled goal indicator")
	detail.queue_free()
	manager.free()
	await process_frame
	print("MUTANT PRESENTATION TESTS: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(0 if failures == 0 else 1)

func _check_pile(actor: CombatSpriteAnimator) -> void:
	var compact: bool = true
	for fragment in actor.rig.defeat_debris.fragments:
		compact = compact and absf((fragment["end"] as Vector2).x) <= actor.rig.master_size.x * 0.14 + 0.001
		compact = compact and float(fragment["arc"]) <= actor.rig.master_size.y * 0.035 + 0.001
		compact = compact and float(fragment["bounce"]) <= actor.rig.master_size.y * 0.009 + 0.001
	check(compact, "major defeat pieces converge near feet with small arc/bounce: " + actor.idle_sheet.resource_path.get_file())
