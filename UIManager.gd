extends CanvasLayer

@onready var building_manager: BuildingManager = get_parent().get_node_or_null("BuildingManager") as BuildingManager

var game_data: Dictionary = {}
var gold_label: Label
var gems_label: Label
var builders_label: Label
var style_label: Label
var league_label: Label
var quest_title_label: Label
var quest_progress_label: Label
var toast_label: Label
var ui_theme: Theme

func _ready() -> void:
	var file := FileAccess.open("res://Data/game_data.json", FileAccess.READ)
	if file:
		var json_string: String = file.get_as_text()
		file.close()
		var json := JSON.new()
		if json.parse(json_string) == OK and json.data is Dictionary:
			game_data = json.data

	ui_theme = create_mobile_theme()

	_setup_gold_and_style_hud()
	_setup_quest_tracker_hud()
	_ensure_sub_modals()
	_style_bottom_bar()

	# Connect Economy, Gems, Builders, Style, Achievements, League & Quest Signals
	GameManager.gold_changed.connect(func(_g: int): _refresh_gold_pill())
	GameManager.gold_cap_changed.connect(func(_g: int, _c: int): _refresh_gold_pill())
	GameManager.gems_changed.connect(_on_gems_changed)
	GameManager.builders_changed.connect(_on_builders_changed)
	GameManager.purchase_failed.connect(_on_purchase_failed)
	GameManager.style_score_changed.connect(_on_style_score_changed)
	GameManager.quest_updated.connect(_on_quest_updated)
	GameManager.quest_completed.connect(_on_quest_completed)
	GameManager.arena_league_changed.connect(_on_arena_league_changed)
	if AchievementManager:
		AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)

	# Initial refresh
	_refresh_gold_pill()
	_on_gems_changed(GameManager.premium_gems)
	_on_builders_changed(GameManager.get_builders_available(), GameManager.builders_total)
	_on_style_score_changed(GameManager.style_score, GameManager.gold_generation_multiplier)
	_on_arena_league_changed(GameManager.arena_wins, GameManager.get_current_league())
	_on_quest_updated(GameManager.current_quest)

	# Connect Bottom Bar Buttons
	if has_node("HBoxContainer/TownHallButton"):
		$HBoxContainer/TownHallButton.pressed.connect(func(): _quick_spawn("TownHall"))
	if has_node("HBoxContainer/HabitatButton"):
		$HBoxContainer/HabitatButton.pressed.connect(func(): _quick_spawn("LavaDragonLair"))
	if has_node("HBoxContainer/BasicButton"):
		$HBoxContainer/BasicButton.pressed.connect(func(): _quick_spawn("GoldMine"))

	if has_node("HBoxContainer/ShopButton"):
		$HBoxContainer/ShopButton.pressed.connect(_on_shop_pressed)
	if has_node("HBoxContainer/FightButton"):
		$HBoxContainer/FightButton.pressed.connect(_on_fight_pressed)

func _ensure_sub_modals() -> void:
	if not has_node("BuildingInfoPanel"):
		var bip_scene: PackedScene = load("res://BuildingInfoPanel.tscn") as PackedScene
		if bip_scene:
			var bip: BuildingInfoPanel = bip_scene.instantiate() as BuildingInfoPanel
			bip.building_manager = building_manager
			add_child(bip)

	var parent_map: Node = get_parent()
	if not parent_map:
		return

	if not parent_map.has_node("DNASplicerUI"):
		var splicer_scene: PackedScene = load("res://Scenes/UI/DNASplicerUI.tscn") as PackedScene
		if splicer_scene:
			parent_map.add_child.call_deferred(splicer_scene.instantiate())

	if not parent_map.has_node("RosterUI"):
		var roster_scene: PackedScene = load("res://Scenes/UI/RosterUI.tscn") as PackedScene
		if roster_scene:
			parent_map.add_child.call_deferred(roster_scene.instantiate())

	if not parent_map.has_node("AchievementsUI"):
		var ach_scene: PackedScene = load("res://Scenes/UI/AchievementsUI.tscn") as PackedScene
		if ach_scene:
			parent_map.add_child.call_deferred(ach_scene.instantiate())

	if not parent_map.has_node("DailyLoginUI"):
		var dl_scene: PackedScene = load("res://Scenes/UI/DailyLoginUI.tscn") as PackedScene
		if dl_scene:
			parent_map.add_child.call_deferred(dl_scene.instantiate())

static func create_mobile_theme() -> Theme:
	var theme := Theme.new()

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color("0c1c36")
	panel_sb.bg_color.a = 0.95
	panel_sb.border_color = Color("e0b243")
	panel_sb.set_border_width_all(3)
	panel_sb.set_corner_radius_all(16)
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panel_sb.shadow_size = 12
	panel_sb.shadow_offset = Vector2(0, 6)
	panel_sb.content_margin_left = 18.0
	panel_sb.content_margin_right = 18.0
	panel_sb.content_margin_top = 16.0
	panel_sb.content_margin_bottom = 16.0
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color("163461")
	btn_normal.border_color = Color("d9a838")
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(12)
	btn_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	btn_normal.shadow_size = 4
	btn_normal.shadow_offset = Vector2(0, 3)
	btn_normal.content_margin_left = 14.0
	btn_normal.content_margin_right = 14.0
	btn_normal.content_margin_top = 9.0
	btn_normal.content_margin_bottom = 9.0

	var btn_hover := btn_normal.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color("214b8a")
	btn_hover.border_color = Color("ffd56b")

	var btn_pressed := btn_normal.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = Color("0d2140")
	btn_pressed.border_color = Color("b88722")
	btn_pressed.shadow_size = 1
	btn_pressed.shadow_offset = Vector2(0, 1)

	var btn_disabled := btn_normal.duplicate() as StyleBoxFlat
	btn_disabled.bg_color = Color("1b2433")
	btn_disabled.border_color = Color("4f5b6e")

	for ctrl_type in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", ctrl_type, btn_normal)
		theme.set_stylebox("hover", ctrl_type, btn_hover)
		theme.set_stylebox("pressed", ctrl_type, btn_pressed)
		theme.set_stylebox("focus", ctrl_type, btn_hover)
		theme.set_stylebox("disabled", ctrl_type, btn_disabled)
		theme.set_color("font_color", ctrl_type, Color("fff6db"))
		theme.set_color("font_hover_color", ctrl_type, Color("ffffff"))
		theme.set_color("font_pressed_color", ctrl_type, Color("ffd56b"))
		theme.set_color("font_disabled_color", ctrl_type, Color("7d8799"))
		theme.set_font_size("font_size", ctrl_type, 15)

	theme.set_color("font_color", "Label", Color("f7f2e4"))
	theme.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.55))
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_font_size("font_size", "Label", 15)

	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color("091529")
	tab_panel.border_color = Color("3b649c")
	tab_panel.set_border_width_all(2)
	tab_panel.set_corner_radius_all(12)
	tab_panel.content_margin_left = 16.0
	tab_panel.content_margin_right = 16.0
	tab_panel.content_margin_top = 16.0
	tab_panel.content_margin_bottom = 16.0
	theme.set_stylebox("panel", "TabContainer", tab_panel)

	var tab_selected := StyleBoxFlat.new()
	tab_selected.bg_color = Color("1f4987")
	tab_selected.border_color = Color("ffd257")
	tab_selected.border_width_top = 3
	tab_selected.border_width_left = 2
	tab_selected.border_width_right = 2
	tab_selected.border_width_bottom = 0
	tab_selected.corner_radius_top_left = 10
	tab_selected.corner_radius_top_right = 10
	tab_selected.content_margin_left = 20.0
	tab_selected.content_margin_right = 20.0
	tab_selected.content_margin_top = 9.0
	tab_selected.content_margin_bottom = 9.0

	var tab_unselected := StyleBoxFlat.new()
	tab_unselected.bg_color = Color("102547")
	tab_unselected.border_color = Color("34578a")
	tab_unselected.border_width_top = 2
	tab_unselected.border_width_left = 1
	tab_unselected.border_width_right = 1
	tab_unselected.corner_radius_top_left = 10
	tab_unselected.corner_radius_top_right = 10
	tab_unselected.content_margin_left = 18.0
	tab_unselected.content_margin_right = 18.0
	tab_unselected.content_margin_top = 9.0
	tab_unselected.content_margin_bottom = 9.0

	var tab_hovered := tab_unselected.duplicate() as StyleBoxFlat
	tab_hovered.bg_color = Color("18386b")
	tab_hovered.border_color = Color("d9a838")

	for ctrl_type in ["TabContainer", "TabBar"]:
		theme.set_stylebox("tab_selected", ctrl_type, tab_selected)
		theme.set_stylebox("tab_unselected", ctrl_type, tab_unselected)
		theme.set_stylebox("tab_hovered", ctrl_type, tab_hovered)
		theme.set_color("font_selected_color", ctrl_type, Color("ffd86b"))
		theme.set_color("font_unselected_color", ctrl_type, Color("a9c1e8"))
		theme.set_color("font_hovered_color", ctrl_type, Color("ffffff"))
		theme.set_font_size("font_size", ctrl_type, 16)

	return theme

func _make_pill(border_col: Color, font_col: Color) -> Array:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0c1e3b")
	sb.bg_color.a = 0.92
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0

	var badge := PanelContainer.new()
	badge.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.add_theme_color_override("font_color", font_col)
	lbl.add_theme_font_size_override("font_size", 14)
	badge.add_child(lbl)
	return [badge, lbl]

func _setup_gold_and_style_hud() -> void:
	var top_left_row := HBoxContainer.new()
	top_left_row.name = "TopLeftHUD"
	top_left_row.theme = ui_theme
	top_left_row.position = Vector2(16, 14)
	top_left_row.add_theme_constant_override("separation", 8)
	add_child(top_left_row)

	var gold_pair: Array = _make_pill(Color("f2c14e"), Color("ffd86b"))
	gold_label = gold_pair[1]
	top_left_row.add_child(gold_pair[0])

	var gem_pair: Array = _make_pill(Color("5ce1e6"), Color("9ef7ff"))
	gems_label = gem_pair[1]
	top_left_row.add_child(gem_pair[0])

	var bld_pair: Array = _make_pill(Color("7dff9b"), Color("b8ffca"))
	builders_label = bld_pair[1]
	top_left_row.add_child(bld_pair[0])

	var style_pair: Array = _make_pill(Color("c58aff"), Color("ebd1ff"))
	style_label = style_pair[1]
	top_left_row.add_child(style_pair[0])

	var lg_pair: Array = _make_pill(Color("ff9e57"), Color("ffd1a8"))
	league_label = lg_pair[1]
	top_left_row.add_child(lg_pair[0])

	toast_label = Label.new()
	toast_label.name = "ToastLabel"
	toast_label.theme = ui_theme
	toast_label.position = Vector2(20, 62)
	toast_label.add_theme_color_override("font_color", Color("ff8585"))
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.visible = false
	add_child(toast_label)

func _setup_quest_tracker_hud() -> void:
	var quest_card := PanelContainer.new()
	quest_card.name = "QuestTrackerCard"
	quest_card.theme = ui_theme
	quest_card.anchor_left = 1.0
	quest_card.anchor_right = 1.0
	quest_card.anchor_top = 0.0
	quest_card.anchor_bottom = 0.0
	quest_card.offset_left = -325.0
	quest_card.offset_right = -16.0
	quest_card.offset_top = 14.0
	quest_card.offset_bottom = 96.0

	var q_sb := StyleBoxFlat.new()
	q_sb.bg_color = Color("0c1e3b")
	q_sb.bg_color.a = 0.93
	q_sb.border_color = Color("ffd257")
	q_sb.set_border_width_all(2)
	q_sb.set_corner_radius_all(14)
	q_sb.content_margin_left = 12.0
	q_sb.content_margin_right = 12.0
	q_sb.content_margin_top = 8.0
	q_sb.content_margin_bottom = 8.0
	quest_card.add_theme_stylebox_override("panel", q_sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	quest_card.add_child(vbox)

	quest_title_label = Label.new()
	quest_title_label.text = "QUEST CHAIN"
	quest_title_label.add_theme_color_override("font_color", Color("ffd86b"))
	quest_title_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(quest_title_label)

	quest_progress_label = Label.new()
	quest_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_progress_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(quest_progress_label)

	add_child(quest_card)

func _style_bottom_bar() -> void:
	var hbox: HBoxContainer = get_node_or_null("HBoxContainer") as HBoxContainer
	if not hbox:
		return

	hbox.theme = ui_theme
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	hbox.offset_top = -72.0
	hbox.offset_bottom = -14.0
	hbox.offset_left = 14.0
	hbox.offset_right = -14.0

	if not hbox.has_node("RosterButton"):
		var r_btn := Button.new()
		r_btn.name = "RosterButton"
		r_btn.text = "Mutant Roster"
		r_btn.pressed.connect(_on_roster_pressed)
		hbox.add_child(r_btn)

	if not hbox.has_node("AchievementsButton"):
		var a_btn := Button.new()
		a_btn.name = "AchievementsButton"
		a_btn.text = "Achievements"
		a_btn.pressed.connect(_on_achievements_pressed)
		hbox.add_child(a_btn)

	var fight_btn: Button = hbox.get_node_or_null("FightButton") as Button
	if fight_btn:
		fight_btn.text = "Enter Colosseum"
		var fight_sb := StyleBoxFlat.new()
		fight_sb.bg_color = Color("7a1c24")
		fight_sb.border_color = Color("ffd257")
		fight_sb.set_border_width_all(2)
		fight_sb.set_corner_radius_all(12)
		fight_sb.content_margin_left = 20.0
		fight_sb.content_margin_right = 20.0
		fight_sb.content_margin_top = 10.0
		fight_sb.content_margin_bottom = 10.0

		var fight_hover := fight_sb.duplicate() as StyleBoxFlat
		fight_hover.bg_color = Color("9c2530")

		fight_btn.add_theme_stylebox_override("normal", fight_sb)
		fight_btn.add_theme_stylebox_override("hover", fight_hover)
		fight_btn.add_theme_stylebox_override("focus", fight_hover)

	var shop_btn: Button = hbox.get_node_or_null("ShopButton") as Button
	if shop_btn:
		shop_btn.text = "Empire Shop"

func _quick_spawn(building_scene_name: String) -> void:
	if AudioManager:
		AudioManager.play_button_click()
	if not building_manager:
		building_manager = get_parent().get_node_or_null("BuildingManager") as BuildingManager
	if not building_manager:
		return
	var path: String = "res://Scenes/Buildings/" + building_scene_name + ".tscn"
	var scene: PackedScene = load(path) as PackedScene
	if scene:
		building_manager.start_placement(scene, 0)

# --- UI SIGNAL HANDLERS ---

func _refresh_gold_pill() -> void:
	if gold_label:
		gold_label.text = "Gold: %d / %d" % [GameManager.current_gold, GameManager.max_gold_capacity]

func _on_gems_changed(new_gems: int) -> void:
	if gems_label:
		gems_label.text = "Gems: %d" % new_gems

func _on_builders_changed(avail: int, total: int) -> void:
	if builders_label:
		builders_label.text = "Builders: %d/%d" % [avail, total]

func _on_style_score_changed(score: int, mult: float) -> void:
	if style_label:
		var pct: int = int(round((mult - 1.0) * 100.0))
		style_label.text = "Style: %d (+%d%% Gold)" % [score, pct]

func _on_arena_league_changed(wins: int, league: Dictionary) -> void:
	if league_label:
		league_label.text = "%s (%dW)" % [str(league.get("name", "Bronze")), wins]

func _on_quest_updated(quest: Dictionary) -> void:
	if not quest_progress_label or not quest_title_label:
		return
	if bool(quest.get("completed", false)):
		quest_title_label.text = "QUEST CHAIN COMPLETE!"
		quest_progress_label.text = "%s (Done!)" % str(quest.get("desc", ""))
	else:
		var reward: int = int(quest.get("reward", 500))
		var gems: int = int(quest.get("gem_reward", 5))
		quest_title_label.text = "QUEST #%d  |  +%dG +%d Gems" % [GameManager._quest_index + 1, reward, gems]
		quest_progress_label.text = "%s  [%d / %d]" % [
			str(quest.get("desc", "Complete Objective")),
			int(quest.get("progress", 0)),
			int(quest.get("target", 1))
		]

func _on_quest_completed(quest: Dictionary, reward_gold: int) -> void:
	_show_toast("Quest Complete: %s (+%d Gold!)" % [str(quest.get("desc", "")), reward_gold], Color("6bff95"))

func _on_achievement_unlocked(ach: Dictionary) -> void:
	_show_toast("Achievement Unlocked: %s (+1%% Gold Buff!)" % str(ach.get("title", "")), Color("63f2ff"))

func _on_purchase_failed(reason: String) -> void:
	push_warning("Action blocked: %s" % reason)
	_show_toast(reason, Color("ff8585"))

func _show_toast(msg: String, col: Color) -> void:
	if toast_label:
		toast_label.text = msg
		toast_label.add_theme_color_override("font_color", col)
		toast_label.visible = true
		get_tree().create_timer(2.8).timeout.connect(func():
			if is_instance_valid(toast_label):
				toast_label.visible = false
		)

func _on_shop_pressed() -> void:
	var shop_ui: Node = get_parent().get_node_or_null("ShopUI")
	if shop_ui and shop_ui.has_method("open_shop"):
		shop_ui.open_shop()

func _on_roster_pressed() -> void:
	var r_ui: Node = get_parent().get_node_or_null("RosterUI")
	if r_ui and r_ui.has_method("open_roster"):
		r_ui.open_roster()

func _on_achievements_pressed() -> void:
	var a_ui: Node = get_parent().get_node_or_null("AchievementsUI")
	if a_ui and a_ui.has_method("open_panel"):
		a_ui.open_panel()

func _on_fight_pressed() -> void:
	if AudioManager:
		AudioManager.play_button_click()
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_combat"):
		main_node.go_to_combat()
