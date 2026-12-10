extends SceneTree
## Native UI, pure filtering, staged selection and the real Main route contract.
var failures: int = 0
var assertions: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	assertions += 1
	if ok: print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func _screen() -> Node:
	var screen: Node = (load("res://Scenes/UI/SquadSelectUI.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	return screen

func _run() -> void:
	var gm: Node = root.get_node("GameManager")
	var original_owned: Array = gm.get("owned_mutants").duplicate(true)
	var old_squad: Array[String] = ArenaSquad._uids.duplicate()
	var economy_timer: Timer = gm.get("_timer")
	var save_timer: Timer = root.get_node("SaveManager").get("_autosave_timer")
	economy_timer.stop()
	save_timer.stop()
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Data/mutants.json"))
	var fixture: Array = []
	for id in ["mutant_063", "mutant_011", "mutant_085"]:
		for mutant in catalog["mutants"]:
			if mutant["id"] == id:
				var copy: Dictionary = mutant.duplicate(true)
				copy["uid"] = "owned-%02d" % fixture.size()
				fixture.append(copy)
				break
	for i in range(15):
		var clone: Dictionary = fixture[i % 3].duplicate(true)
		clone["uid"] = "owned-%02d" % fixture.size()
		clone["level"] = i + 2
		clone["hp"] = 100 + i * 30
		fixture.append(clone)
	gm.set("owned_mutants", fixture)
	ArenaSquad._uids.clear()
	var snapshot: Array = fixture.duplicate(true)
	var balances: Array = [gm.get("current_gold"), gm.get("premium_gems"), gm.get("arena_wins")]
	check(ArenaSquad.query(fixture).size() == 18, "owned instances are not collapsed into catalog templates")
	var matches: Array[Dictionary] = ArenaSquad.query(fixture, "Aether")
	check(not matches.is_empty() and matches.all(func(m: Dictionary) -> bool: return m["id"] == "mutant_063"), "gene filter matches secondary Aether on Sovereign")
	check(ArenaSquad.query(fixture, "Aqua").is_empty(), "missing gene produces an honest empty result")
	check(ArenaSquad.genes(fixture[2]) == ["Pyro"], "legacy single-element owned mutants filter by their own primary gene")
	check(ArenaSquad.query(fixture, "Terra", "Rare").all(func(m: Dictionary) -> bool: return m["id"] == "mutant_011"), "gene and rarity filters combine")
	check(ArenaSquad.query(fixture, "", "", "Ranged").all(func(m: Dictionary) -> bool: return str(m["attack_type"]).to_lower() == "ranged"), "attack-type filter uses real metadata")
	check(ArenaSquad.query(fixture, "", "", "", "Name", "  SoVeReIgN ").size() == 6, "case-insensitive trimmed name search finds actual owned copies")
	for sort_key in ["HP", "Attack", "Defense", "Speed", "Level", "Rarity"]:
		var ordered: Array[Dictionary] = ArenaSquad.query(fixture, "", "", "", sort_key)
		var correct: bool = true
		for i in range(1, ordered.size()):
			correct = correct and ArenaSquad._sort_value(ordered[i - 1], sort_key) >= ArenaSquad._sort_value(ordered[i], sort_key)
		check(correct, "descending actual owned stat sort: " + sort_key)
	check(ArenaSquad.query(fixture, "", "", "", "HP") == ArenaSquad.query(fixture, "", "", "", "HP"), "sort ties are deterministic by name and owned UID")
	check(ArenaSquad.auto_fill(["owned-00"], fixture)[0] == "owned-00", "Auto-fill never replaces/reorders the player's existing choice")
	var screen: Node = _screen()
	for name in ["Squad_Backdrop", "Squad_Panel", "Squad_Start_Button", "Squad_Button_Blue"]:
		var texture: Texture2D = load("res://Assets/UI/Squad/" + name + ".png")
		check(texture != null and texture.get_width() > 0, "original generated UI asset imports in engine: " + name)
	var gold_plate: StyleBoxTexture = screen.start_button.get_theme_stylebox("normal")
	check(gold_plate.texture.resource_path.ends_with("ReferenceSkin/Button_Gold.png"), "native Start uses the text-free gold frame extracted from the supplied reference")
	check(screen.start_button.disabled and screen.draft.is_empty(), "new pre-battle menu starts with an explicit empty draft")
	screen.call("_toggle", "owned-00")
	screen.call("_toggle", "owned-01")
	screen.call("_toggle", "owned-02")
	screen.call("_toggle", "owned-03")
	check(screen.draft == ["owned-00", "owned-01", "owned-02"] and not screen.start_button.disabled, "three formation slots reject a fourth addition")
	check(ArenaSquad._uids.is_empty(), "editing draft does not prematurely commit preferences")
	(screen.get("_gene_buttons")["Aqua"] as Button).pressed.emit()
	check(screen.filtered.is_empty() and screen.draft.size() == 3 and not screen.start_button.disabled, "filtering never removes or disables a valid hidden selection")
	screen.call("_reset_filters")
	screen.call("_turn_page", 1)
	check(screen.page == 1 and screen.get("_grid").get_child_count() == 6 and screen.next_button.disabled, "real pagination bounds a page to twelve owned cards")
	screen.call("_set_gene", "Prism")
	check(screen.page == 0 and screen.filtered.size() == 6 and screen.previous_button.disabled, "filtering resets pagination and recomputes button bounds")
	screen.call("_toggle", "owned-01")
	screen.call("_auto_fill")
	check(screen.draft.size() == 3 and screen.draft[0] == "owned-00" and screen.draft[1] == "owned-02", "Auto-fill uses all owned mutants, not only the filtered page")
	screen.call("_reset_filters")
	for viewport in [Vector2i(1920,1080), Vector2i(1280,720), Vector2i(1024,768), Vector2i(844,390), Vector2i(568,320), Vector2i(390,844), Vector2i(320,568)]:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.content_scale_size = Vector2i.ZERO
		root.size = viewport
		await process_frame
		await process_frame
		screen.call("_relayout")
		await process_frame
		check(screen.back_button.size.x < 150, "Back remains compact instead of inheriting horizontal expansion: " + str(viewport))
		var medallions: Dictionary = screen.get("_gene_buttons")
		var gene_targets: bool = medallions.size() == 8
		for chip in medallions.values():
			gene_targets = gene_targets and chip.size.x >= 44 and chip.size.x <= 76 and chip.size.y >= 64 and chip.size.y <= 92 and chip.toggle_mode
		check(gene_targets, "all seven native gene medallions plus ALL retain readable labels and touch targets: " + str(viewport))
		if viewport.x == 1280:
			check(screen.get("_grid").columns == 5, "1280px roster uses five substantial cards, not tiny eight-column tiles")
		var desktop: bool = viewport.x >= 1000 and viewport.y >= 640
		check((screen.get("_selected_panel").get_parent() == screen.get("_column")) == desktop, "formation is fixed on desktop and joins body scrolling on small screens: " + str(viewport))
		if desktop:
			var screen_bounds := Rect2(Vector2.ZERO, Vector2(viewport))
			check(screen.get("_pages").get_parent() == screen.get("_footer") and screen_bounds.encloses(screen.previous_button.get_global_rect()) and screen_bounds.encloses(screen.next_button.get_global_rect()), "desktop pagination stays visible in the fixed reference-style footer: " + str(viewport))
			var roster_scroll: ScrollContainer = screen.get("_scroll")
			var grid: GridContainer = screen.get("_grid")
			check(roster_scroll.size.y >= 220, "desktop reserves a full card row of scrollable roster space: " + str(viewport))
			check(roster_scroll.get_global_rect().encloses(grid.get_child(0).get_global_rect().grow(-1)), "first owned card is fully visible without scrolling past filters: " + str(viewport))
		var visible_rect := Rect2(Vector2.ZERO, Vector2(viewport))
		var inside: bool = true
		for button in [screen.back_button, screen.auto_button, screen.start_button]:
			inside = inside and visible_rect.encloses(button.get_global_rect().grow(-0.5)) and button.size.y >= 44
		check(inside, "Back/Auto-fill/Start remain visible with 44px native targets: " + str(viewport))
		var content: Control = screen.get("_body")
		var scroll: Control = screen.get("_scroll")
		check(content.size.x <= scroll.size.x + 1, "owned roster wraps without horizontal overflow: " + str(viewport))
	screen.call("_cancel")
	await process_frame
	check(ArenaSquad._uids.is_empty(), "Cancel discards the whole local draft")

	# Test actual Main.go_to_combat without transitions/saving via a recording
	# override of only the final launch. This is not a fake alternate game flow.
	var router: Node = load("res://Scripts/tests/fixtures/SquadRouteProbe.gd").new()
	root.add_child(router)
	router.go_to_combat()
	var chooser: Node = router.get("_squad_selector")
	router.go_to_combat()
	check(is_instance_valid(chooser) and router.get_child_count() == 1 and router.launches.is_empty(), "normal Fight route opens one selector, not battle or duplicate menus")
	chooser.call("_cancel")
	await process_frame
	check(router.launches.is_empty() and router.get("_squad_selector") == null, "Back from the real route launches no encounter")
	router.go_to_combat()
	chooser = router.get("_squad_selector")
	chooser.call("_toggle", "owned-00")
	chooser.call("_toggle", "owned-01")
	chooser.call("_toggle", "owned-02")
	chooser.call("_start")
	check(router.launches.size() == 1 and router.launches[0]["replay"].is_empty() and router.launches[0]["squad"][0]["uid"] == "owned-00", "Start hands the ordered three-instance squad to normal combat, not replay/exhibition")
	await process_frame
	var replay: Dictionary = {"seed": 45, "player_dicts": [], "enemy_dicts": []}
	router.go_to_combat(replay)
	check(router.launches.size() == 2 and router.launches[1]["replay"] == replay and router.launches[1]["squad"].is_empty() and router.get_child_count() == 0, "existing deterministic replay bypasses selection without altering its snapshot")
	router.queue_free()

	# Inventory can change while the screen is open. Recheck ownership at Start.
	screen = _screen()
	screen.call("_clear_draft")
	screen.call("_toggle", "owned-00")
	screen.call("_toggle", "owned-01")
	screen.call("_toggle", "owned-02")
	gm.set("owned_mutants", fixture.slice(1))
	screen.call("_start")
	check(not screen.get("_leaving") and screen.start_button.disabled and not screen.draft.has("owned-00"), "Start revalidates ownership and refuses a consumed/missing selected instance")
	screen.call("_cancel")
	await process_frame
	gm.set("owned_mutants", fixture.slice(0, 2))
	screen = _screen()
	screen.call("_auto_fill")
	check(screen.draft.size() == 2 and screen.start_button.disabled and screen.auto_button.disabled, "fewer than three owned mutants cannot launch or fabricate squad members")
	screen.call("_cancel")
	await process_frame
	check(fixture == snapshot and [gm.get("current_gold"), gm.get("premium_gems"), gm.get("arena_wins")] == balances, "all filtering/selection/routing/Cancel tests mutate no stats, currency or league progression")
	gm.set("owned_mutants", original_owned)
	ArenaSquad._uids = old_squad
	economy_timer.start()
	save_timer.start()
	print("SQUAD SELECT TESTS: %s (%d assertions, %d failures)" % ["PASS" if failures == 0 else "FAIL", assertions, failures])
	quit(0 if failures == 0 else 1)
