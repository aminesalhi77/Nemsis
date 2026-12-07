extends CanvasLayer

const UIManagerScript = preload("res://UIManager.gd")
const TH_LV2_TOOLTIP: String = "Requires Town Hall Level 2"

@onready var panel: PanelContainer = $PanelContainer
@onready var vbox: VBoxContainer = $PanelContainer/VBoxContainer
@onready var tab_container: TabContainer = $PanelContainer/VBoxContainer/TabContainer
@onready var building_manager: BuildingManager = get_parent().get_node_or_null("BuildingManager") as BuildingManager

var backdrop: ColorRect
var close_button: Button
var title_label: Label
var dna_splicer_button: Button

var _gated_buttons: Array[Button] = []

const BUILDING_COSTS: Dictionary = {
	"TownHall": 0,
	"GoldMine": 150,
	"Marketplace": 250,
	"ManaWell": 250,
	"Aviary": 300,
	"LavaDragonLair": 300,
	"MilitaryBarracks": 350,
	"DefenseTower": 250,
	"Blacksmith": 300,
	"DNASplicer": 600
}

func _ready() -> void:
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()
	panel.theme = ui_theme

	_setup_backdrop()
	_setup_header_and_close_button()
	_ensure_extra_shop_buttons()
	_style_tabs_and_cards()
	_connect_shop_buttons()

	GameManager.town_hall_level_changed.connect(func(_lv: int): _refresh_town_hall_gating())
	GameManager.buildings_updated.connect(_refresh_town_hall_gating)

	_refresh_town_hall_gating()
	panel.hide()
	if backdrop:
		backdrop.hide()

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

	if not vbox.has_node("GoldDivider"):
		var divider := ColorRect.new()
		divider.name = "GoldDivider"
		divider.custom_minimum_size = Vector2(0, 2)
		divider.color = Color(0.88, 0.70, 0.26, 0.55)
		vbox.add_child(divider)
		vbox.move_child(divider, 1)

func _ensure_extra_shop_buttons() -> void:
	var economy: GridContainer = tab_container.get_node_or_null("Economy") as GridContainer
	if economy and not economy.has_node("ManaWellButton"):
		var mana_btn := Button.new()
		mana_btn.name = "ManaWellButton"
		economy.add_child(mana_btn)

	var military: GridContainer = tab_container.get_node_or_null("Military") as GridContainer
	if military and not military.has_node("BlacksmithButton"):
		var smith_btn := Button.new()
		smith_btn.name = "BlacksmithButton"
		military.add_child(smith_btn)

	var core: GridContainer = tab_container.get_node_or_null("Core") as GridContainer
	if core:
		if not core.has_node("DNASplicerButton"):
			dna_splicer_button = Button.new()
			dna_splicer_button.name = "DNASplicerButton"
			core.add_child(dna_splicer_button)
		else:
			dna_splicer_button = core.get_node("DNASplicerButton") as Button

		if not core.has_node("LavaLairButton"):
			var lair_btn := Button.new()
			lair_btn.name = "LavaLairButton"
			core.add_child(lair_btn)

func _style_tabs_and_cards() -> void:
	tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_container.tabs_visible = true

	var tab_names: Dictionary = {
		"Economy": "Economy",
		"Military": "Military",
		"Core": "Core & Labs"
	}

	var button_labels: Dictionary = {
		"GoldMineButton": "Gold Mine (150G)\n2x2 Resource",
		"MarketplaceButton": "Marketplace (250G)\n2x2 Trade Hub",
		"ManaWellButton": "Mana Well (250G)\n2x2 Arcane Font",
		"BarracksButton": "Military Barracks (350G)\n2x2 Garrison",
		"DefenseTowerButton": "Defense Tower (250G)\n1x1 Bastion",
		"BlacksmithButton": "Blacksmith (300G)\n2x2 War Forge",
		"TownHallButton": "Town Hall (Free)\n4x4 Citadel Core",
		"AviaryButton": "Aetherian Aviary (300G)\n3x3 Habitat",
		"LavaLairButton": "Lava Dragon Lair (300G)\n3x3 Pyro Habitat",
		"DNASplicerButton": "DNA Splicer (600G)\n3x3 Fusion Chamber"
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
				btn.custom_minimum_size = Vector2(260, 88)
				if button_labels.has(btn.name):
					btn.set_meta("base_label", button_labels[btn.name])
					btn.text = button_labels[btn.name]

func _connect_shop_buttons() -> void:
	_gated_buttons.clear()

	# ECONOMY TAB
	var economy: GridContainer = tab_container.get_node_or_null("Economy") as GridContainer
	if economy:
		_bind_spawn_btn(economy, "GoldMineButton", "GoldMine")
		_bind_spawn_btn(economy, "MarketplaceButton", "Marketplace")
		_bind_spawn_btn(economy, "ManaWellButton", "ManaWell")

	# MILITARY TAB (All gated behind Town Hall Level 2+)
	var military: GridContainer = tab_container.get_node_or_null("Military") as GridContainer
	if military:
		_bind_spawn_btn(military, "BarracksButton", "MilitaryBarracks", true)
		_bind_spawn_btn(military, "DefenseTowerButton", "DefenseTower", true)
		_bind_spawn_btn(military, "BlacksmithButton", "Blacksmith", true)

	# CORE TAB (DNASplicer gated behind Town Hall Level 2+)
	var core: GridContainer = tab_container.get_node_or_null("Core") as GridContainer
	if core:
		_bind_spawn_btn(core, "TownHallButton", "TownHall")
		_bind_spawn_btn(core, "AviaryButton", "Aviary")
		_bind_spawn_btn(core, "LavaLairButton", "LavaDragonLair")
		_bind_spawn_btn(core, "DNASplicerButton", "DNASplicer", true)

func _bind_spawn_btn(parent: Node, btn_name: String, scene_name: String, requires_th_lv2: bool = false) -> void:
	var btn: Button = parent.get_node_or_null(btn_name) as Button
	if not btn:
		return
	btn.pressed.connect(func(): _spawn(scene_name, requires_th_lv2))
	if requires_th_lv2:
		_gated_buttons.append(btn)

func _refresh_town_hall_gating() -> void:
	var th_placed: bool = GameManager.has_placed_town_hall()
	var th_lv: int = GameManager.get_town_hall_level() if th_placed else 1
	var unlocked: bool = th_placed and th_lv >= 2

	for btn in _gated_buttons:
		if not is_instance_valid(btn):
			continue
		var base_txt: String = str(btn.get_meta("base_label", btn.text))
		btn.disabled = not unlocked
		if unlocked:
			btn.text = base_txt
			btn.tooltip_text = "Unlocked (Town Hall Lv.%d)" % th_lv
			btn.modulate = Color.WHITE
		else:
			btn.text = "%s\n[Locked: TH Lv.2]" % base_txt.split("\n")[0]
			btn.tooltip_text = TH_LV2_TOOLTIP
			btn.modulate = Color(0.68, 0.72, 0.78, 0.92)

func open_shop() -> void:
	_refresh_town_hall_gating()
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

func _spawn(building_name: String, requires_th_lv2: bool = false) -> void:
	if requires_th_lv2:
		if not GameManager.has_placed_town_hall() or GameManager.get_town_hall_level() < 2:
			GameManager.purchase_failed.emit(TH_LV2_TOOLTIP)
			return

	var cost: int = int(BUILDING_COSTS.get(building_name, 0))
	if cost > 0 and not GameManager.spend_gold(cost):
		return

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
