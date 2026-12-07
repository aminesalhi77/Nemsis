extends CanvasLayer

@onready var building_manager: BuildingManager = get_parent().get_node_or_null("BuildingManager") as BuildingManager

var game_data: Dictionary = {}
var gold_label: Label
var style_label: Label
var roster_label: Label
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
	_ensure_info_panel_and_splicer_ui()
	_style_bottom_bar()

	# Connect Economy, Style Score, Roster & Quest Signals
	GameManager.gold_changed.connect(_on_gold_changed)
	GameManager.purchase_failed.connect(_on_purchase_failed)
	GameManager.style_score_changed.connect(_on_style_score_changed)
	GameManager.quest_updated.connect(_on_quest_updated)
	GameManager.quest_completed.connect(_on_quest_completed)
	GameManager.mutants_inventory_changed.connect(_on_roster_changed)

	# Initial refresh
	_on_style_score_changed(GameManager.style_score, GameManager.gold_generation_multiplier)
	_on_quest_updated(GameManager.current_quest)
	_on_roster_changed()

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

func _ensure_info_panel_and_splicer_ui() -> void:
	if not has_node("BuildingInfoPanel"):
		var bip_scene: PackedScene = load("res://BuildingInfoPanel.tscn") as PackedScene
		if bip_scene:
			var bip: BuildingInfoPanel = bip_scene.instantiate() as BuildingInfoPanel
			bip.building_manager = building_manager
			add_child(bip)

	var parent_map: Node = get_parent()
	if parent_map and not parent_map.has_node("DNASplicerUI"):
		var splicer_scene: PackedScene = load("res://Scenes/UI/DNASplicerUI.tscn") as PackedScene
		if splicer_scene:
			parent_map.add_child.call_deferred(splicer_scene.instantiate())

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
	panel_sb.content_margin_left = 20.0
	panel_sb.content_margin_right = 20.0
	panel_sb.content_margin_top = 18.0
	panel_sb.content_margin_bottom = 18.0
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color("163461")
	btn_normal.border_color = Color("d9a838")
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(12)
	btn_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	btn_normal.shadow_size = 4
	btn_normal.shadow_offset = Vector2(0, 3)
	btn_normal.content_margin_left = 18.0
	btn_normal.content_margin_right = 18.0
	btn_normal.content_margin_top = 10.0
	btn_normal.content_margin_bottom = 10.0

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
		theme.set_font_size("font_size", ctrl_type, 16)

	theme.set_color("font_color", "Label", Color("f7f2e4"))
	theme.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.55))
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_font_size("font_size", "Label", 16)

	var tab_panel := StyleBoxFlat.new()
	tab_panel.bg_color = Color("091529")
	tab_panel.border_color = Color("3b649c")
	tab_panel.set_border_width_all(2)
	tab_panel.set_corner_radius_all(12)
	tab_panel.content_margin_left = 18.0
	tab_panel.content_margin_right = 18.0
	tab_panel.content_margin_top = 18.0
	tab_panel.content_margin_bottom = 18.0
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
	tab_selected.content_margin_left = 24.0
	tab_selected.content_margin_right = 24.0
	tab_selected.content_margin_top = 10.0
	tab_selected.content_margin_bottom = 10.0

	var tab_unselected := StyleBoxFlat.new()
	tab_unselected.bg_color = Color("102547")
	tab_unselected.border_color = Color("34578a")
	tab_unselected.border_width_top = 2
	tab_unselected.border_width_left = 1
	tab_unselected.border_width_right = 1
	tab_unselected.corner_radius_top_left = 10
	tab_unselected.corner_radius_top_right = 10
	tab_unselected.content_margin_left = 22.0
	tab_unselected.content_margin_right = 22.0
	tab_unselected.content_margin_top = 10.0
	tab_unselected.content_margin_bottom = 10.0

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
		theme.set_font_size("font_size", ctrl_type, 17)

	return theme

func _setup_gold_and_style_hud() -> void:
	var top_left_row := HBoxContainer.new()
	top_left_row.name = "TopLeftHUD"
	top_left_row.theme = ui_theme
	top_left_row.position = Vector2(20, 18)
	top_left_row.add_theme_constant_override("separation", 12)
	add_child(top_left_row)

	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color("0c1e3b")
	badge_sb.bg_color.a = 0.92
	badge_sb.border_color = Color("f2c14e")
	badge_sb.set_border_width_all(2)
	badge_sb.set_corner_radius_all(20)
	badge_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	badge_sb.shadow_size = 6
	badge_sb.content_margin_left = 16.0
	badge_sb.content_margin_right = 18.0
	badge_sb.content_margin_top = 8.0
	badge_sb.content_margin_bottom = 8.0

	# Gold Pill
	var gold_badge := PanelContainer.new()
	gold_badge.add_theme_stylebox_override("panel", badge_sb)
	gold_label = Label.new()
	gold_label.text = "Gold: %d" % GameManager.current_gold
	gold_label.add_theme_color_override("font_color", Color("ffd86b"))
	gold_label.add_theme_font_size_override("font_size", 18)
	gold_badge.add_child(gold_label)
	top_left_row.add_child(gold_badge)

	# Style Score Pill
	var style_sb := badge_sb.duplicate() as StyleBoxFlat
	style_sb.border_color = Color("5ce1e6")
	var style_badge := PanelContainer.new()
	style_badge.add_theme_stylebox_override("panel", style_sb)
	style_label = Label.new()
	style_label.add_theme_color_override("font_color", Color("a8f5ff"))
	style_label.add_theme_font_size_override("font_size", 15)
	style_badge.add_child(style_label)
	top_left_row.add_child(style_badge)

	# Owned Mutants Pill
	var roster_sb := badge_sb.duplicate() as StyleBoxFlat
	roster_sb.border_color = Color("c58aff")
	var roster_badge := PanelContainer.new()
	roster_badge.add_theme_stylebox_override("panel", roster_sb)
	roster_label = Label.new()
	roster_label.add_theme_color_override("font_color", Color("ebd1ff"))
	roster_label.add_theme_font_size_override("font_size", 15)
	roster_badge.add_child(roster_label)
	top_left_row.add_child(roster_badge)

	# Toast Notification
	toast_label = Label.new()
	toast_label.name = "ToastLabel"
	toast_label.theme = ui_theme
	toast_label.position = Vector2(24, 74)
	toast_label.add_theme_color_override("font_color", Color("ff8585"))
	toast_label.add_theme_font_size_override("font_size", 16)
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
	quest_card.offset_left = -335.0
	quest_card.offset_right = -20.0
	quest_card.offset_top = 18.0
	quest_card.offset_bottom = 104.0

	var q_sb := StyleBoxFlat.new()
	q_sb.bg_color = Color("0c1e3b")
	q_sb.bg_color.a = 0.93
	q_sb.border_color = Color("ffd257")
	q_sb.set_border_width_all(2)
	q_sb.set_corner_radius_all(14)
	q_sb.content_margin_left = 14.0
	q_sb.content_margin_right = 14.0
	q_sb.content_margin_top = 10.0
	q_sb.content_margin_bottom = 10.0
	quest_card.add_theme_stylebox_override("panel", q_sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	quest_card.add_child(vbox)

	quest_title_label = Label.new()
	quest_title_label.text = "ACTIVE QUEST"
	quest_title_label.add_theme_color_override("font_color", Color("ffd86b"))
	quest_title_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(quest_title_label)

	quest_progress_label = Label.new()
	quest_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_progress_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(quest_progress_label)

	add_child(quest_card)

func _style_bottom_bar() -> void:
	var hbox: HBoxContainer = get_node_or_null("HBoxContainer") as HBoxContainer
	if not hbox:
		return

	hbox.theme = ui_theme
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 14)
	hbox.offset_top = -76.0
	hbox.offset_bottom = -16.0
	hbox.offset_left = 20.0
	hbox.offset_right = -20.0

	var fight_btn: Button = hbox.get_node_or_null("FightButton") as Button
	if fight_btn:
		fight_btn.text = "Enter Battle"
		var fight_sb := StyleBoxFlat.new()
		fight_sb.bg_color = Color("7a1c24")
		fight_sb.border_color = Color("ffd257")
		fight_sb.set_border_width_all(2)
		fight_sb.set_corner_radius_all(12)
		fight_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
		fight_sb.shadow_size = 5
		fight_sb.content_margin_left = 24.0
		fight_sb.content_margin_right = 24.0
		fight_sb.content_margin_top = 12.0
		fight_sb.content_margin_bottom = 12.0

		var fight_hover := fight_sb.duplicate() as StyleBoxFlat
		fight_hover.bg_color = Color("9c2530")

		fight_btn.add_theme_stylebox_override("normal", fight_sb)
		fight_btn.add_theme_stylebox_override("hover", fight_hover)
		fight_btn.add_theme_stylebox_override("focus", fight_hover)

	var shop_btn: Button = hbox.get_node_or_null("ShopButton") as Button
	if shop_btn:
		shop_btn.text = "Empire Shop"

func _quick_spawn(building_scene_name: String) -> void:
	if not building_manager:
		building_manager = get_parent().get_node_or_null("BuildingManager") as BuildingManager
	if not building_manager:
		return
	var path: String = "res://Scenes/Buildings/" + building_scene_name + ".tscn"
	var scene: PackedScene = load(path) as PackedScene
	if scene:
		building_manager.start_placement(scene)

# --- UI SIGNAL HANDLERS ---

func _on_gold_changed(new_amount: int) -> void:
	if gold_label:
		gold_label.text = "Gold: %d" % new_amount

func _on_style_score_changed(score: int, mult: float) -> void:
	if style_label:
		var pct: int = int(round((mult - 1.0) * 100.0))
		style_label.text = "Style: %d (+%d%% Yield)" % [score, pct]

func _on_roster_changed() -> void:
	if roster_label:
		var t2_count: int = GameManager.get_owned_mutants_by_tier(2).size()
		roster_label.text = "Mutants: %d (T2: %d)" % [GameManager.owned_mutants.size(), t2_count]

func _on_quest_updated(quest: Dictionary) -> void:
	if not quest_progress_label or not quest_title_label:
		return
	if bool(quest.get("completed", false)):
		quest_title_label.text = "ALL QUESTS COMPLETE!"
		quest_progress_label.text = "%s (Done!)" % str(quest.get("desc", ""))
	else:
		var reward: int = int(quest.get("reward", 1000))
		quest_title_label.text = "QUEST  |  Reward: +%dG" % reward
		quest_progress_label.text = "%s  [%d / %d]" % [
			str(quest.get("desc", "Complete Objective")),
			int(quest.get("progress", 0)),
			int(quest.get("target", 1))
		]

func _on_quest_completed(quest: Dictionary, reward_gold: int) -> void:
	_show_toast("Quest Complete: %s (+%d Gold!)" % [str(quest.get("desc", "")), reward_gold], Color("6bff95"))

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

func _on_fight_pressed() -> void:
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_combat"):
		main_node.go_to_combat()
