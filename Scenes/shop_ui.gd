extends CanvasLayer

const UIManagerScript = preload("res://UIManager.gd")
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")
const TH_LV2_TOOLTIP: String = "Requires Town Hall Level 2"
const LARGE_GOLD_CONFIRM_THRESHOLD: int = 350

@onready var panel: PanelContainer = $PanelContainer
@onready var vbox: VBoxContainer = $PanelContainer/VBoxContainer
@onready var tab_container: TabContainer = $PanelContainer/VBoxContainer/TabContainer
@onready var building_manager: BuildingManager = get_parent().get_node_or_null("BuildingManager") as BuildingManager

var backdrop: ColorRect
var close_button: Button
var title_label: Label
var dna_splicer_button: Button
var builder_hut_button: Button

var _shop_button_entries: Array[Dictionary] = []

const BUILDING_COSTS: Dictionary = {
	"TownHall": 0,
	"GoldMine": 150,
	"GoldVault": 300,
	"Marketplace": 250,
	"ManaWell": 250,
	"Aviary": 300,
	"LavaDragonLair": 300,
	"MilitaryBarracks": 350,
	"DefenseTower": 250,
	"Blacksmith": 300,
	"DNASplicer": 600,
	"BuilderHut": 450,
	"ImperialStatue": 220,
	"CrystalFont": 380
}

const BUILDING_TOOLTIPS: Dictionary = {
	"TownHall": "Cost: Free | Income: 35 Gold/5s | Vault: +1,500 Cap (4x4 Core)",
	"GoldMine": "Cost: 150 Gold | Income: 25 Gold/5s | Storage: 300 (2x2)",
	"GoldVault": "Cost: 300 Gold | Income: 0/5s | Vault Capacity: +4,000 Gold (2x2)",
	"Marketplace": "Cost: 250 Gold | Income: 20 Gold/5s | Vault: +500 Cap (2x2)",
	"ManaWell": "Cost: 250 Gold | Income: 20 Gold/5s | Storage: 250 (2x2)",
	"BuilderHut": "Cost: 450 Gold | Unlocks +1 Permanent Sanctuary Builder (2x1)",
	"MilitaryBarracks": "Cost: 350 Gold | Income: 8 Gold/5s | Garrison (+10 Style)",
	"DefenseTower": "Cost: 250 Gold | Income: 5 Gold/5s | Bastion (+10 Style)",
	"Blacksmith": "Cost: 300 Gold | Income: 10 Gold/5s | War Forge (+10 Style)",
	"Aviary": "Cost: 300 Gold | Income: 18 Gold/5s | Aetherian Habitat (+12 Style)",
	"LavaDragonLair": "Cost: 300 Gold | Income: 18 Gold/5s | Pyro Habitat (+12 Style)",
	"DNASplicer": "Cost: 600 Gold | Income: 12 Gold/5s | Splice Tier 2 Hybrids (3x3)",
	"ImperialStatue": "Cost: 220 Gold | Decoration: +20 Style Score (+10% Gold Yield!)",
	"CrystalFont": "Cost: 380 Gold | Decoration: +30 Style Score (+15% Gold Yield!)"
}

func _ready() -> void:
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()
	panel.theme = ui_theme

	_setup_backdrop()
	_setup_header_and_close_button()
	_ensure_extra_shop_buttons()
	_style_tabs_and_cards()
	_connect_shop_buttons()

	GameManager.town_hall_level_changed.connect(func(_lv: int): _refresh_shop_states())
	GameManager.buildings_updated.connect(_refresh_shop_states)
	GameManager.gold_changed.connect(func(_g: int): _refresh_shop_states())
	GameManager.gems_changed.connect(func(_gm: int): _refresh_shop_states())

	_refresh_shop_states()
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
	vbox.add_theme_constant_override("separation", 12)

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

	title_label.text = "Empire Shop  (Hover for Stats • Press 'R' while placing to rotate 90°)"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 20)
	title_label.add_theme_color_override("font_color", Color("ffd86b"))

	close_button = header.get_node_or_null("CloseButton") as Button
	if not close_button:
		close_button = Button.new()
		close_button.name = "CloseButton"
		header.add_child(close_button)

	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.tooltip_text = "Close Shop"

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
	if economy:
		if not economy.has_node("ManaWellButton"):
			var mana_btn := Button.new()
			mana_btn.name = "ManaWellButton"
			economy.add_child(mana_btn)
		if not economy.has_node("GoldVaultButton"):
			var vault_btn := Button.new()
			vault_btn.name = "GoldVaultButton"
			economy.add_child(vault_btn)
		if not economy.has_node("BuilderHutButton"):
			builder_hut_button = Button.new()
			builder_hut_button.name = "BuilderHutButton"
			economy.add_child(builder_hut_button)
		else:
			builder_hut_button = economy.get_node("BuilderHutButton") as Button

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

	var decor: GridContainer = tab_container.get_node_or_null("Decorations") as GridContainer
	if not decor:
		decor = GridContainer.new()
		decor.name = "Decorations"
		decor.columns = 2
		tab_container.add_child(decor)

	if not decor.has_node("StatueButton"):
		var s_btn := Button.new()
		s_btn.name = "StatueButton"
		decor.add_child(s_btn)
	if not decor.has_node("FountainButton"):
		var f_btn := Button.new()
		f_btn.name = "FountainButton"
		decor.add_child(f_btn)
	if not decor.has_node("GemBuilderButton"):
		var gb_btn := Button.new()
		gb_btn.name = "GemBuilderButton"
		decor.add_child(gb_btn)

func _style_tabs_and_cards() -> void:
	tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_container.tabs_visible = true

	var tab_names: Dictionary = {
		"Economy": "Economy & Vaults",
		"Military": "Military",
		"Core": "Core & Labs",
		"Decorations": "Decor & Builders"
	}

	var button_labels: Dictionary = {
		"GoldMineButton": "Gold Mine (150G)\n2x2 Resource",
		"GoldVaultButton": "Gold Vault (300G)\n2x2 +4,000 Gold Cap",
		"MarketplaceButton": "Marketplace (250G)\n2x2 Trade Hub",
		"ManaWellButton": "Mana Well (250G)\n2x2 Arcane Font",
		"BuilderHutButton": "Builder Hut (450G)\n2x1 +1 Max Builder",
		"BarracksButton": "Military Barracks (350G)\n2x2 Garrison",
		"DefenseTowerButton": "Defense Tower (250G)\n1x1 Bastion",
		"BlacksmithButton": "Blacksmith (300G)\n2x2 War Forge",
		"TownHallButton": "Town Hall (Free)\n4x4 Citadel Core",
		"AviaryButton": "Aetherian Aviary (300G)\n3x3 Habitat",
		"LavaLairButton": "Lava Dragon Lair (300G)\n3x3 Pyro Habitat",
		"DNASplicerButton": "DNA Splicer (600G)\n3x3 Fusion Chamber",
		"StatueButton": "Imperial Statue (220G)\n1x2 +20 Style Score",
		"FountainButton": "Crystal Fountain (380G)\n2x2 +30 Style Score",
		"GemBuilderButton": "Hire Instant Builder\nCosts %d Gems (+1 Builder)" % GameManager.get_next_builder_gem_cost()
	}

	for i in range(tab_container.get_tab_count()):
		var grid: GridContainer = tab_container.get_tab_control(i) as GridContainer
		if not grid:
			continue

		if tab_names.has(grid.name):
			tab_container.set_tab_title(i, tab_names[grid.name])

		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 14)

		for child in grid.get_children():
			if child is Button:
				var btn: Button = child as Button
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn.custom_minimum_size = Vector2(250, 82)
				if button_labels.has(btn.name):
					btn.set_meta("base_label", button_labels[btn.name])
					btn.text = button_labels[btn.name]

func _connect_shop_buttons() -> void:
	_shop_button_entries.clear()

	var economy: GridContainer = tab_container.get_node_or_null("Economy") as GridContainer
	if economy:
		_bind_spawn_btn(economy, "GoldMineButton", "GoldMine")
		_bind_spawn_btn(economy, "GoldVaultButton", "GoldVault")
		_bind_spawn_btn(economy, "MarketplaceButton", "Marketplace")
		_bind_spawn_btn(economy, "ManaWellButton", "ManaWell")
		_bind_spawn_btn(economy, "BuilderHutButton", "BuilderHut")

	var military: GridContainer = tab_container.get_node_or_null("Military") as GridContainer
	if military:
		_bind_spawn_btn(military, "BarracksButton", "MilitaryBarracks", true)
		_bind_spawn_btn(military, "DefenseTowerButton", "DefenseTower", true)
		_bind_spawn_btn(military, "BlacksmithButton", "Blacksmith", true)

	var core: GridContainer = tab_container.get_node_or_null("Core") as GridContainer
	if core:
		_bind_spawn_btn(core, "TownHallButton", "TownHall")
		_bind_spawn_btn(core, "AviaryButton", "Aviary")
		_bind_spawn_btn(core, "LavaLairButton", "LavaDragonLair")
		_bind_spawn_btn(core, "DNASplicerButton", "DNASplicer", true)

	var decor: GridContainer = tab_container.get_node_or_null("Decorations") as GridContainer
	if decor:
		_bind_spawn_btn(decor, "StatueButton", "ImperialStatue")
		_bind_spawn_btn(decor, "FountainButton", "CrystalFont")
		var gb_btn: Button = decor.get_node_or_null("GemBuilderButton") as Button
		if gb_btn:
			gb_btn.pressed.connect(func():
				var gem_cost: int = GameManager.get_next_builder_gem_cost()
				ConfirmDialogScript.prompt(self, "Spend %d Gems to hire a permanent Sanctuary Builder?" % gem_cost, func():
					if GameManager.buy_builder_hut():
						_refresh_shop_states()
				)
			)

func _bind_spawn_btn(parent: Node, btn_name: String, scene_name: String, requires_th_lv2: bool = false) -> void:
	var btn: Button = parent.get_node_or_null(btn_name) as Button
	if not btn:
		return
	btn.pressed.connect(func(): _request_spawn(scene_name, requires_th_lv2))
	_shop_button_entries.append({
		"button": btn,
		"scene_name": scene_name,
		"requires_th_lv2": requires_th_lv2
	})

func _refresh_shop_states() -> void:
	var th_placed: bool = GameManager.has_placed_town_hall()
	var th_lv: int = GameManager.get_town_hall_level() if th_placed else 1
	var th_unlocked: bool = th_placed and th_lv >= 2

	for entry in _shop_button_entries:
		var btn: Button = entry["button"] as Button
		if not is_instance_valid(btn):
			continue

		var scene_name: String = str(entry["scene_name"])
		var req_th2: bool = bool(entry["requires_th_lv2"])
		var cost: int = int(BUILDING_COSTS.get(scene_name, 0))
		var base_txt: String = str(btn.get_meta("base_label", btn.text))
		var base_tip: String = str(BUILDING_TOOLTIPS.get(scene_name, "Cost: %d Gold" % cost))

		if req_th2 and not th_unlocked:
			btn.disabled = true
			btn.text = "%s\n[Locked: TH Lv.2]" % base_txt.split("\n")[0]
			btn.tooltip_text = "%s\n(%s)" % [base_tip, TH_LV2_TOOLTIP]
			btn.modulate = Color(0.58, 0.62, 0.68, 0.90)
		elif GameManager.current_gold < cost:
			btn.disabled = true
			btn.text = "%s\n[Need %dG]" % [base_txt.split("\n")[0], cost]
			btn.tooltip_text = "%s\nNot enough Gold! (%d / %dG)" % [base_tip, GameManager.current_gold, cost]
			btn.modulate = Color(0.55, 0.58, 0.64, 0.88)
		else:
			btn.disabled = false
			btn.text = base_txt
			btn.tooltip_text = base_tip
			btn.modulate = Color.WHITE

	var decor: GridContainer = tab_container.get_node_or_null("Decorations") as GridContainer
	if decor:
		var gb_btn: Button = decor.get_node_or_null("GemBuilderButton") as Button
		if gb_btn:
			var gem_cost: int = GameManager.get_next_builder_gem_cost()
			gb_btn.text = "Hire Instant Builder\nCosts %d Gems (+1 Builder)" % gem_cost
			gb_btn.tooltip_text = "Cost: %d Gems | Permanently adds +1 Sanctuary Builder" % gem_cost
			gb_btn.disabled = GameManager.premium_gems < gem_cost
			gb_btn.modulate = Color(0.55, 0.58, 0.64, 0.88) if gb_btn.disabled else Color.WHITE

func open_shop() -> void:
	_refresh_shop_states()
	if backdrop:
		backdrop.show()
	panel.show()

func close_shop() -> void:
	panel.hide()
	if backdrop:
		backdrop.hide()

func _unhandled_input(event: InputEvent) -> void:
	if panel.visible and event.is_action_pressed("ui_cancel"):
		close_shop()
		get_viewport().set_input_as_handled()

func _request_spawn(building_name: String, requires_th_lv2: bool = false) -> void:
	var cost: int = int(BUILDING_COSTS.get(building_name, 0))
	if cost >= LARGE_GOLD_CONFIRM_THRESHOLD:
		ConfirmDialogScript.prompt(self, "Spend %d Gold to construct %s?" % [cost, building_name], func():
			_spawn(building_name, requires_th_lv2)
		)
	else:
		_spawn(building_name, requires_th_lv2)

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
			building_manager.start_placement(scene, cost)
	else:
		push_error("Could not find building scene: " + path)
