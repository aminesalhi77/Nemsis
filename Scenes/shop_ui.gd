extends CanvasLayer

const UIManagerScript = preload("res://UIManager.gd")

@onready var panel: PanelContainer = $PanelContainer
@onready var vbox: VBoxContainer = $PanelContainer/VBoxContainer
@onready var tab_container: TabContainer = $PanelContainer/VBoxContainer/TabContainer
@onready var building_manager: BuildingManager = get_parent().get_node_or_null("BuildingManager") as BuildingManager

var backdrop: ColorRect
var close_button: Button
var title_label: Label

func _ready() -> void:
	# Apply the shared mobile deep-blue & gold theme
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()
	panel.theme = ui_theme

	_setup_backdrop()
	_setup_header_and_close_button()
	_style_tabs_and_cards()

	panel.hide()
	if backdrop:
		backdrop.hide()

	# ECONOMY TAB
	var economy: GridContainer = tab_container.get_node("Economy") as GridContainer
	economy.get_node("GoldMineButton").pressed.connect(func(): _spawn("GoldMine"))
	economy.get_node("MarketplaceButton").pressed.connect(func(): _spawn("Marketplace"))

	# MILITARY TAB
	var military: GridContainer = tab_container.get_node("Military") as GridContainer
	military.get_node("BarracksButton").pressed.connect(func(): _spawn("MilitaryBarracks"))
	military.get_node("DefenseTowerButton").pressed.connect(func(): _spawn("DefenseTower"))

	# CORE TAB
	var core: GridContainer = tab_container.get_node("Core") as GridContainer
	core.get_node("TownHallButton").pressed.connect(func(): _spawn("TownHall"))
	core.get_node("AviaryButton").pressed.connect(func(): _spawn("Aviary"))

func _setup_backdrop() -> void:
	backdrop = get_node_or_null("ModalBackdrop") as ColorRect
	if not backdrop:
		backdrop = ColorRect.new()
		backdrop.name = "ModalBackdrop"
		backdrop.color = Color(0.02, 0.05, 0.12, 0.62)
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(backdrop)
		move_child(backdrop, 0)

	backdrop.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			close_shop()
	)

func _setup_header_and_close_button() -> void:
	vbox.add_theme_constant_override("separation", 14)

	var header: HBoxContainer = vbox.get_node_or_null("HeaderBar") as HBoxContainer
	if not header:
		header = HBoxContainer.new()
		header.name = "HeaderBar"
		header.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_child(header)
		vbox.move_child(header, 0)

	title_label = header.get_node_or_null("TitleLabel") as Label
	if not title_label:
		title_label = Label.new()
		title_label.name = "TitleLabel"
		header.add_child(title_label)

	title_label.text = "Empire Shop"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 26)
	title_label.add_theme_color_override("font_color", Color("ffd86b"))

	close_button = header.get_node_or_null("CloseButton") as Button
	if not close_button:
		close_button = Button.new()
		close_button.name = "CloseButton"
		header.add_child(close_button)

	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.tooltip_text = "Close Shop"

	var close_normal := StyleBoxFlat.new()
	close_normal.bg_color = Color("7d1d28")
	close_normal.border_color = Color("f0b94a")
	close_normal.set_border_width_all(2)
	close_normal.set_corner_radius_all(10)
	close_normal.content_margin_left = 12.0
	close_normal.content_margin_right = 12.0
	close_normal.content_margin_top = 6.0
	close_normal.content_margin_bottom = 6.0

	var close_hover := close_normal.duplicate() as StyleBoxFlat
	close_hover.bg_color = Color("a62634")
	close_hover.border_color = Color("ffe082")

	var close_pressed := close_normal.duplicate() as StyleBoxFlat
	close_pressed.bg_color = Color("541118")

	close_button.add_theme_stylebox_override("normal", close_normal)
	close_button.add_theme_stylebox_override("hover", close_hover)
	close_button.add_theme_stylebox_override("pressed", close_pressed)
	close_button.add_theme_stylebox_override("focus", close_hover)

	if not close_button.pressed.is_connected(close_shop):
		close_button.pressed.connect(close_shop)

	# Decorative gold divider below header
	if not vbox.has_node("GoldDivider"):
		var divider := ColorRect.new()
		divider.name = "GoldDivider"
		divider.custom_minimum_size = Vector2(0, 2)
		divider.color = Color(0.88, 0.70, 0.26, 0.55)
		vbox.add_child(divider)
		vbox.move_child(divider, 1)

func _style_tabs_and_cards() -> void:
	tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_container.tabs_visible = true

	var tab_names: Dictionary = {
		"Economy": "Economy",
		"Military": "Military",
		"Core": "Core"
	}

	var button_labels: Dictionary = {
		"GoldMineButton": "Gold Mine\n(2x2 Resource)",
		"MarketplaceButton": "Marketplace\n(2x2 Trade Hub)",
		"BarracksButton": "Military Barracks\n(2x2 Garrison)",
		"DefenseTowerButton": "Defense Tower\n(1x1 Bastion)",
		"TownHallButton": "Town Hall\n(4x4 Citadel Core)",
		"AviaryButton": "Aetherian Aviary\n(3x3 Habitat)"
	}

	for i in range(tab_container.get_tab_count()):
		var grid: GridContainer = tab_container.get_tab_control(i) as GridContainer
		if not grid:
			continue

		if tab_names.has(grid.name):
			tab_container.set_tab_title(i, tab_names[grid.name])

		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 18)

		for child in grid.get_children():
			if child is Button:
				var btn: Button = child as Button
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn.custom_minimum_size = Vector2(260, 96)
				if button_labels.has(btn.name):
					btn.text = button_labels[btn.name]

func open_shop() -> void:
	if backdrop:
		backdrop.show()
	panel.show()

func close_shop() -> void:
	panel.hide()
	if backdrop:
		backdrop.hide()

func _unhandled_input(event: InputEvent) -> void:
	if panel.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_shop()
		get_viewport().set_input_as_handled()

func _spawn(building_name: String) -> void:
	var path: String = "res://Scenes/Buildings/" + building_name + ".tscn"
	var scene: PackedScene = load(path) as PackedScene

	if scene:
		close_shop()
		if not building_manager:
			building_manager = get_parent().get_node_or_null("BuildingManager") as BuildingManager
		if building_manager:
			building_manager.start_placement(scene)
	else:
		push_error("Could not find building scene: " + path)
