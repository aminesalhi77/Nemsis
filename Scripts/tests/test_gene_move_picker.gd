extends SceneTree
var failures: int = 0
var assertions: int = 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	assertions += 1
	if ok: print("PASS: " + message)
	else:
		failures += 1
		push_error("FAIL: " + message)
func run() -> void:
	var scene: Node = (load("res://Scenes/combat_scene.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var tm: Node = scene.get("turn_manager")
	tm.combat_active = false
	var dragon := CharacterStats.new("Crystalline Sovereign",500,50,20,30,CharacterStats.Element.PRISM,"mutant_063")
	var cheese := CharacterStats.new("Cheester",500,50,20,30,CharacterStats.Element.MECHA,"mutant_011")
	var team: Array[CharacterStats] = [dragon,cheese]
	var queue: Array[CharacterStats] = [dragon]
	tm.set("player_team",team)
	tm.set("turn_queue",queue)
	scene.set("is_auto_battle",false)
	scene.set("_is_animating_turn",false)
	scene.set("_presentation_busy",false)
	scene.set("_match_over",false)
	var picker: OptionButton = scene.get("gene_move_picker")
	scene.call("_refresh_gene_picker",dragon,true)
	check(picker.item_count == 4 and picker.visible and not picker.disabled,"real battle UI offers four dragon gene moves")
	picker.select(2)
	scene.call("_on_gene_move_selected",2)
	var controller: Node = scene.get("visual_controller")
	check(controller.call("current_gene_move",dragon)["gene"] == "Aether","real UI selection reaches the battle director's Aether contract")
	scene.call("_set_combat_buttons_enabled",false)
	check(picker.disabled,"move choice locks during an attack")
	scene.call("_on_gene_move_selected",0)
	check(controller.call("current_gene_move",dragon)["gene"] == "Aether","disabled selector cannot change a committed move")
	scene.call("_refresh_gene_picker",cheese,true)
	check(picker.item_count == 2,"switching active mutant exposes Cheester's two attacks")
	scene.call("_refresh_gene_picker",dragon,true)
	check(picker.selected == 2,"returning to the dragon preserves the explicit move choice")
	for viewport in [Vector2(1920,1080),Vector2(1280,720),Vector2(844,390),Vector2(568,320),Vector2(390,844)]:
		var ui: Control = scene.get("_ui_root")
		ui.size=viewport
		scene.call("_layout_combat_hud_regions",viewport)
		var rect: Rect2=picker.get_rect()
		var actions: Control=ui.get_node("BottomCenterActions")
		check(rect.position.x >= -0.01 and rect.end.x <= viewport.x + 0.01 and rect.position.y >= 0,"move picker stays within viewport " + str(viewport))
		check(rect.size.y >= 44 and rect.end.y <= actions.get_rect().position.y - 1,"44px move picker clears action buttons " + str(viewport))
	check(dragon.current_mana == 0 and dragon.current_health == 500,"choosing moves spends no mana and mutates no health")
	var strike: Button=scene.get("attack_button")
	var special: Button=scene.get("special_button")
	check(strike.tooltip_text.contains("25 mana") and special.tooltip_text.contains("100 mana"),"existing Strike/Special mana contract remains visible")
	tm.combat_active = false
	scene.queue_free()
	await process_frame
	print("GENE PICKER TESTS: %s (%d assertions, %d failures)" % ["PASS" if failures == 0 else "FAIL",assertions,failures])
	quit(0 if failures == 0 else 1)
