extends CanvasLayer

@onready var building_manager: BuildingManager = get_parent().get_node_or_null("BuildingManager") as BuildingManager

var game_data: Dictionary = {}
var gold_label: Label
var toast_label: Label
var ui_theme: Theme

func _ready() -> void:
	# 1. Load JSON safely
	var file := FileAccess.open("res://Data/game_data.json", FileAccess.READ)
	if file:
		var json_string: String = file.get_as_text()
		file.close()

		var json := JSON.new()
		var error: Error = json.parse(json_string)
		if error == OK and json.data is Dictionary:
			game_data = json.data
		else:
			push_error("JSON Parse Error: " + json.get_error_message())
	else:
		push_error("Could not find game_data.json!")

	# 2. Build Mobile Deep-Blue & Gold Theme
	ui_theme = create_mobile_theme()

	# 3. Set up Top-Left Gold Pill Badge
	_setup_gold_hud()

	# 4. Style Bottom Action Bar & Buttons
	_style_bottom_bar()

	# 5. Connect to Economy Autoload
	GameManager.gold_changed.connect(_on_gold_changed)
	GameManager.purchase_failed.connect(_on_purchase_failed)

	# 6. Connect UI Buttons
	if has_node("HBoxContainer/TownHallButton"):
		$HBoxContainer/TownHallButton.pressed.connect(func(): _quick_spawn("TownHall"))
	if has_node("HBoxContainer/HabitatButton"):
		$HBoxContainer/HabitatButton.pressed.connect(func(): _quick_spawn("LavaDragonLair"))
	if has_node("HBoxContainer/BasicButton"):
		$HBoxContainer/BasicButton.pressed.connect(func(): _quick_spawn("GoldMine"))

	if has_node("HBoxContainer/ShopButton"):
		$HBoxContainer/ShopButton.pressed.connect(_on_shop_pressed)
	else:
		push_error("Could not find ShopButton in HBoxContainer!")

	if has_node("HBoxContainer/FightButton"):
		$HBoxContainer/FightButton.pressed.connect(_on_fight_pressed)
	else:
		push_error("Could not find FightButton in HBoxContainer!")

static func create_mobile_theme() -> Theme:
	var theme := Theme.new()

	# --- PanelContainer (Deep Royal Blue + Gold Trim) ---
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

	# --- Standard Mobile Buttons ---
	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color("163461")
	btn_normal.border_color = Color("d9a838")
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(12)
	btn_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	btn_normal.shadow_size = 4
	btn_normal.shadow_offset = Vector2(0, 3)
	btn_normal.content_margin_left = 20.0
	btn_normal.content_margin_right = 20.0
	btn_normal.content_margin_top = 12.0
	btn_normal.content_margin_bottom = 12.0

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

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("disabled", "Button", btn_disabled)

	theme.set_color("font_color", "Button", Color("fff6db"))
	theme.set_color("font_hover_color", "Button", Color("ffffff"))
	theme.set_color("font_pressed_color", "Button", Color("ffd56b"))
	theme.set_color("font_disabled_color", "Button", Color("7d8799"))
	theme.set_font_size("font_size", "Button", 17)

	# --- Labels ---
	theme.set_color("font_color", "Label", Color("f7f2e4"))
	theme.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.55))
	theme.set_constant("shadow_offset_x", "Label", 1)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_font_size("font_size", "Label", 16)

	# --- TabContainer & TabBar (Clear Economy / Military / Core Tabs) ---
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

func _setup_gold_hud() -> void:
	var hud_badge := PanelContainer.new()
	hud_badge.name = "GoldBadge"
	hud_badge.theme = ui_theme
	hud_badge.position = Vector2(20, 20)

	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color("0c1e3b")
	badge_sb.bg_color.a = 0.92
	badge_sb.border_color = Color("f2c14e")
	badge_sb.set_border_width_all(2)
	badge_sb.set_corner_radius_all(22)
	badge_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	badge_sb.shadow_size = 6
	badge_sb.content_margin_left = 18.0
	badge_sb.content_margin_right = 20.0
	badge_sb.content_margin_top = 10.0
	badge_sb.content_margin_bottom = 10.0
	hud_badge.add_theme_stylebox_override("panel", badge_sb)

	gold_label = Label.new()
	gold_label.name = "GoldLabel"
	gold_label.text = "Gold: %d" % GameManager.current_gold
	gold_label.add_theme_color_override("font_color", Color("ffd86b"))
	gold_label.add_theme_font_size_override("font_size", 20)
	hud_badge.add_child(gold_label)
	add_child(hud_badge)

	# Floating notification label for purchase errors
	toast_label = Label.new()
	toast_label.name = "ToastLabel"
	toast_label.theme = ui_theme
	toast_label.position = Vector2(24, 82)
	toast_label.add_theme_color_override("font_color", Color("ff7b7b"))
	toast_label.add_theme_font_size_override("font_size", 16)
	toast_label.visible = false
	add_child(toast_label)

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

	# Highlight the Fight CTA button in warm crimson/gold so combat stands out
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

# --- UI SIGNAL FUNCTIONS ---

func _on_gold_changed(new_amount: int) -> void:
	if gold_label:
		gold_label.text = "Gold: %d" % new_amount

func _on_purchase_failed(reason: String) -> void:
	push_warning("Purchase failed: %s" % reason)
	if toast_label:
		toast_label.text = reason
		toast_label.visible = true
		get_tree().create_timer(2.5).timeout.connect(func():
			if is_instance_valid(toast_label):
				toast_label.visible = false
		)

func _on_shop_pressed() -> void:
	var shop_ui: Node = get_parent().get_node_or_null("ShopUI")
	if shop_ui and shop_ui.has_method("open_shop"):
		shop_ui.open_shop()
	else:
		push_error("Could not find ShopUI node!")

func _on_fight_pressed() -> void:
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_combat"):
		main_node.go_to_combat()
	else:
		push_error("Could not find /root/Main node to switch scenes!")
