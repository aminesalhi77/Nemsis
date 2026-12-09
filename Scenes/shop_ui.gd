extends CanvasLayer

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")
const TH_LV2_TOOLTIP: String = "Requires Town Hall Level 2"
const LARGE_GOLD_CONFIRM_THRESHOLD: int = 350

@onready var panel: PanelContainer = get_node_or_null("PanelContainer") as PanelContainer
@onready var vbox: VBoxContainer = get_node_or_null("PanelContainer/VBoxContainer") as VBoxContainer
@onready var tab_container: TabContainer = get_node_or_null("PanelContainer/VBoxContainer/TabContainer") as TabContainer
@onready var building_manager: BuildingManager = get_parent().get_node_or_null("BuildingManager") as BuildingManager if get_parent() else null

var backdrop: ColorRect
var close_button: Button
var title_label: Label
var dna_splicer_button: Button
var builder_hut_button: Button
var daily_deal_label: Label
var daily_deal_timer_label: Label
var daily_deal_buy_button: Button
var inventory_list_vbox: VBoxContainer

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
	if panel:
		panel.theme = ui_theme
		panel.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(18.0, 14.0))
		# Responsive mobile-friendly centering so Shop scales cleanly across 16:9, 18:9 & 20:9 screens
		UIResponsiveScript.fit_panel(panel, Vector2(840, 590), 18.0)

	_setup_backdrop()
	_setup_header_and_close_button()
	_ensure_extra_shop_buttons()
	_style_tabs_and_cards()
	_connect_shop_buttons()
	get_viewport().size_changed.connect(_on_shop_viewport_resized)

	GameManager.town_hall_level_changed.connect(func(_lv: int): _refresh_shop_states())
	GameManager.buildings_updated.connect(_refresh_shop_states)
	GameManager.gold_changed.connect(func(_g: int): _refresh_shop_states())
	GameManager.gems_changed.connect(func(_gm: int): _refresh_shop_states())
	GameManager.daily_deal_updated.connect(_refresh_shop_states)
	GameManager.inventory_changed.connect(_refresh_inventory_tab)

	_refresh_shop_states()
	_refresh_inventory_tab()
	panel.hide()
	if backdrop:
		backdrop.hide()

func _on_shop_viewport_resized() -> void:
	if not panel:
		return
	var fitted: Vector2 = UIResponsiveScript.fit_panel(panel, Vector2(840, 590), 14.0)
	var single_col: bool = fitted.x < 560.0
	if title_label:
		title_label.clip_text = true
		title_label.add_theme_font_size_override("font_size", 15 if single_col else 20)
	if tab_container:
		var tab_bar: TabBar = tab_container.get_tab_bar()
		if tab_bar:
			tab_bar.clip_tabs = true
		for i in range(tab_container.get_tab_count()):
			var page: Control = tab_container.get_tab_control(i)
			var grid: GridContainer = page as GridContainer
			if not grid and page is ScrollContainer and page.get_child_count() > 0:
				grid = page.get_child(0) as GridContainer
			if grid:
				grid.columns = 1 if single_col else 2
				for child in grid.get_children():
					if child is Button:
						(child as Button).custom_minimum_size = Vector2(maxf(180.0, fitted.x - 64.0) if single_col else 220.0, 74.0 if single_col else 82.0)

func _process(_delta: float) -> void:
	if panel and panel.visible and daily_deal_timer_label:
		var rem: int = GameManager.get_daily_deal_seconds_remaining()
		var hrs: int = rem / 3600
		var mins: int = (rem % 3600) / 60
		var secs: int = rem % 60
		daily_deal_timer_label.text = "Next Daily Refresh in: %02d:%02d:%02d" % [hrs, mins, secs]

func _setup_backdrop() -> void:
	backdrop = get_node_or_null("ModalBackdrop") as ColorRect
	if not backdrop:
		backdrop = ColorRect.new()
		backdrop.name = "ModalBackdrop"
		backdrop.color = Color(0.02, 0.05, 0.12, 0.68)
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(backdrop)
		move_child(backdrop, 0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	if panel:
		panel.mouse_filter = Control.MOUSE_FILTER_STOP

	backdrop.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			close_shop()
			backdrop.accept_event()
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
			builder_hut_button = economy.get_node_or_null("BuilderHutButton") as Button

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
			dna_splicer_button = core.get_node_or_null("DNASplicerButton") as Button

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

	# --- TASK 13: DAILY DEAL TAB (24h Discounted Gem Offer) ---
	var deal_tab: VBoxContainer = tab_container.get_node_or_null("DailyDeal") as VBoxContainer
	if not deal_tab:
		deal_tab = VBoxContainer.new()
		deal_tab.name = "DailyDeal"
		deal_tab.alignment = BoxContainer.ALIGNMENT_CENTER
		deal_tab.add_theme_constant_override("separation", 12)
		tab_container.add_child(deal_tab)

		var hdr := Label.new()
		hdr.text = "⚡ 24-HOUR FLASH SANCTUARY DEAL ⚡"
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_size_override("font_size", 22)
		hdr.add_theme_color_override("font_color", Color("ffd86b"))
		deal_tab.add_child(hdr)

		daily_deal_timer_label = Label.new()
		daily_deal_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		daily_deal_timer_label.add_theme_font_size_override("font_size", 14)
		daily_deal_timer_label.add_theme_color_override("font_color", Color("63f2ff"))
		deal_tab.add_child(daily_deal_timer_label)

		daily_deal_label = Label.new()
		daily_deal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		daily_deal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		daily_deal_label.add_theme_font_size_override("font_size", 16)
		deal_tab.add_child(daily_deal_label)

		daily_deal_buy_button = Button.new()
		daily_deal_buy_button.custom_minimum_size = Vector2(340, 56)
		daily_deal_buy_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		daily_deal_buy_button.pressed.connect(_on_buy_daily_deal_pressed)
		deal_tab.add_child(daily_deal_buy_button)

	# --- TASK 16: INVENTORY SYSTEM TAB ---
	var inv_tab: VBoxContainer = tab_container.get_node_or_null("Inventory") as VBoxContainer
	if not inv_tab:
		inv_tab = VBoxContainer.new()
		inv_tab.name = "Inventory"
		inv_tab.add_theme_constant_override("separation", 10)
		tab_container.add_child(inv_tab)

		var inv_hdr := Label.new()
		inv_hdr.text = "🎒 SANCTUARY CONSUMABLE INVENTORY"
		inv_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inv_hdr.add_theme_font_size_override("font_size", 19)
		inv_hdr.add_theme_color_override("font_color", Color("ffd86b"))
		inv_tab.add_child(inv_hdr)

		inventory_list_vbox = VBoxContainer.new()
		inventory_list_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		inventory_list_vbox.add_theme_constant_override("separation", 8)
		inv_tab.add_child(inventory_list_vbox)

func _style_tabs_and_cards() -> void:
	tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_container.tabs_visible = true

	var tab_names: Dictionary = {
		"Economy": "Economy & Vaults",
		"Military": "Military",
		"Core": "Core & Labs",
		"Decorations": "Decor & Builders",
		"DailyDeal": "Daily Deal",
		"Inventory": "Inventory"
	}

	for t_idx in range(tab_container.get_tab_count()):
		var ctrl: Control = tab_container.get_tab_control(t_idx)
		if ctrl and tab_names.has(ctrl.name):
			tab_container.set_tab_title(t_idx, tab_names[ctrl.name])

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
		var ctrl: Control = tab_container.get_tab_control(i)
		var grid: GridContainer = ctrl as GridContainer
		if not grid:
			continue

		var tab_title: String = str(tab_names.get(grid.name, grid.name))
		var sc := ScrollContainer.new()
		sc.name = grid.name
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var idx: int = grid.get_index()
		tab_container.remove_child(grid)
		tab_container.add_child(sc)
		tab_container.move_child(sc, idx)
		grid.name = "Grid"
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(grid)
		tab_container.set_tab_title(idx, tab_title)

		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 14)

		for child in grid.get_children():
			if child is Button:
				var btn: Button = child as Button
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn.custom_minimum_size = Vector2(220, 82)
				if button_labels.has(btn.name):
					btn.set_meta("base_label", button_labels[btn.name])
					btn.text = button_labels[btn.name]
	_on_shop_viewport_resized()

func _get_shop_grid(tab_name: String) -> GridContainer:
	if not tab_container:
		return null
	var node: Node = tab_container.get_node_or_null(tab_name)
	if node is GridContainer:
		return node as GridContainer
	if node is ScrollContainer:
		return node.get_node_or_null("Grid") as GridContainer
	return null

func _connect_shop_buttons() -> void:
	_shop_button_entries.clear()

	var economy: GridContainer = _get_shop_grid("Economy")
	if economy:
		_bind_spawn_btn(economy, "GoldMineButton", "GoldMine")
		_bind_spawn_btn(economy, "GoldVaultButton", "GoldVault")
		_bind_spawn_btn(economy, "MarketplaceButton", "Marketplace")
		_bind_spawn_btn(economy, "ManaWellButton", "ManaWell")
		_bind_spawn_btn(economy, "BuilderHutButton", "BuilderHut")

	var military: GridContainer = _get_shop_grid("Military")
	if military:
		_bind_spawn_btn(military, "BarracksButton", "MilitaryBarracks", true)
		_bind_spawn_btn(military, "DefenseTowerButton", "DefenseTower", true)
		_bind_spawn_btn(military, "BlacksmithButton", "Blacksmith", true)

	var core: GridContainer = _get_shop_grid("Core")
	if core:
		_bind_spawn_btn(core, "TownHallButton", "TownHall")
		_bind_spawn_btn(core, "AviaryButton", "Aviary")
		_bind_spawn_btn(core, "LavaLairButton", "LavaDragonLair")
		_bind_spawn_btn(core, "DNASplicerButton", "DNASplicer", true)

	var decor: GridContainer = _get_shop_grid("Decorations")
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
		var is_th: bool = (scene_name.to_lower() == "townhall")
		var req_th: int = GameManager.get_required_th_for_building(scene_name)
		if bool(entry["requires_th_lv2"]):
			req_th = maxi(req_th, 2)
		var built_count: int = GameManager.get_building_count_by_type(scene_name)
		var max_allowed: int = GameManager.get_max_building_count_for_th(scene_name, th_lv)
		var cost: int = int(BUILDING_COSTS.get(scene_name, 0))
		var raw_base_txt: String = str(btn.get_meta("base_label", btn.text))
		var title_line: String = raw_base_txt.split("\n")[0]
		var sub_line: String = raw_base_txt.split("\n")[1] if raw_base_txt.split("\n").size() > 1 else ""
		var base_tip: String = str(BUILDING_TOOLTIPS.get(scene_name, "Cost: %d Gold" % cost))

		if not is_th and not th_placed:
			btn.disabled = true
			btn.text = "%s\n[Build Town Hall First!]" % title_line
			btn.tooltip_text = "%s\nPlace your Town Hall first to unlock Sanctuary construction!" % base_tip
			btn.modulate = Color(0.58, 0.62, 0.68, 0.90)
		elif req_th > th_lv or (req_th >= 2 and not th_unlocked):
			btn.disabled = true
			btn.text = "%s\n[Locked: TH Lv.%d]" % [title_line, req_th]
			btn.tooltip_text = "%s\n(Requires Town Hall Level %d)" % [base_tip, req_th]
			btn.modulate = Color(0.58, 0.62, 0.68, 0.90)
		elif built_count >= max_allowed:
			btn.disabled = true
			var cap_hint: String = "Max Built (%d/%d)" % [built_count, max_allowed] if (is_th or th_lv >= 3) else "Max (%d/%d • Upgrade TH)" % [built_count, max_allowed]
			btn.text = "%s\n[%s]" % [title_line, cap_hint]
			btn.tooltip_text = "%s\nReached limit (%d/%d) for Town Hall Lv.%d." % [base_tip, built_count, max_allowed, th_lv]
			btn.modulate = Color(0.58, 0.62, 0.68, 0.90)
		elif GameManager.current_gold < cost:
			btn.disabled = true
			btn.text = "%s (%d/%d)\n[Need %dG]" % [title_line, built_count, max_allowed, cost]
			btn.tooltip_text = "%s\nNot enough Gold! (%d / %dG)" % [base_tip, GameManager.current_gold, cost]
			btn.modulate = Color(0.55, 0.58, 0.64, 0.88)
		else:
			btn.disabled = false
			btn.text = "%s (%d/%d)\n%s" % [title_line, built_count, max_allowed, sub_line]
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

	_refresh_daily_deal_ui()

func _refresh_daily_deal_ui() -> void:
	if not daily_deal_label or not daily_deal_buy_button:
		return
	var deal: Dictionary = GameManager.get_current_daily_deal()
	var title: String = str(deal.get("title", "Rare Mutant Egg"))
	var desc: String = str(deal.get("desc", "Special 24h Sanctuary Offer"))
	var cost: int = int(deal.get("gem_cost", 12))
	var orig: int = int(deal.get("original_gems", 30))
	var bought: bool = bool(deal.get("purchased", false))

	daily_deal_label.text = "%s\n%s\nRegular Price: %d Gems  →  TODAY ONLY: %d Gems!" % [title, desc, orig, cost]
	if bought:
		daily_deal_buy_button.text = "✓ CLAIMED TODAY (Come back tomorrow!)"
		daily_deal_buy_button.disabled = true
	elif GameManager.premium_gems < cost:
		daily_deal_buy_button.text = "Need %d Gems (You have %d)" % [cost, GameManager.premium_gems]
		daily_deal_buy_button.disabled = true
	else:
		daily_deal_buy_button.text = "💎 Buy Daily Deal (%d Gems)" % cost
		daily_deal_buy_button.disabled = false

func _on_buy_daily_deal_pressed() -> void:
	var res: Dictionary = GameManager.purchase_daily_deal()
	if bool(res.get("ok", false)):
		var scene_to_spawn: String = str(res.get("spawn_scene", ""))
		if not scene_to_spawn.is_empty():
			var packed_path: String = "res://Scenes/Buildings/%s.tscn" % scene_to_spawn
			if ResourceLoader.exists(packed_path):
				var packed_scn: PackedScene = load(packed_path) as PackedScene
				if not building_manager and get_parent():
					building_manager = get_parent().get_node_or_null("BuildingManager") as BuildingManager
				if packed_scn and building_manager:
					close_shop()
					building_manager.start_placement(packed_scn, 0)
					return
	_refresh_shop_states()

func _refresh_inventory_tab() -> void:
	if not inventory_list_vbox:
		return
	for child in inventory_list_vbox.get_children():
		child.queue_free()

	for item_id in GameManager.INVENTORY_CATALOG.keys():
		var meta: Dictionary = GameManager.INVENTORY_CATALOG[item_id]
		var qty: int = int(GameManager.inventory.get(item_id, 0))

		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(12.0, 8.0))

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		row.add_child(hb)

		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.text = "%s  (x%d)\n%s" % [str(meta.get("name", item_id)), qty, str(meta.get("desc", ""))]
		info_lbl.add_theme_font_size_override("font_size", 14)
		hb.add_child(info_lbl)

		var use_btn := Button.new()
		use_btn.text = "Use Item" if qty > 0 else "Out of Stock"
		use_btn.custom_minimum_size = Vector2(140, 44)
		use_btn.disabled = qty <= 0
		var captured_id: String = str(item_id)
		use_btn.pressed.connect(func():
			GameManager.use_inventory_item(captured_id)
			_refresh_inventory_tab()
		)
		hb.add_child(use_btn)

		inventory_list_vbox.add_child(row)

func open_inventory_tab() -> void:
	open_shop()
	for i in range(tab_container.get_tab_count()):
		var ctrl: Control = tab_container.get_tab_control(i)
		if ctrl and ctrl.name == "Inventory":
			tab_container.current_tab = i
			break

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
	var is_th: bool = (building_name.to_lower() == "townhall")
	var th_placed: bool = GameManager.has_placed_town_hall()
	if not is_th and not th_placed:
		GameManager.purchase_failed.emit("Place your Town Hall first to unlock Sanctuary construction!")
		return

	var th_lv: int = GameManager.get_town_hall_level() if th_placed else 1
	var req_th: int = maxi(GameManager.get_required_th_for_building(building_name), 2 if requires_th_lv2 else 1)
	if req_th > th_lv:
		GameManager.purchase_failed.emit("Requires Town Hall Level %d!" % req_th)
		return

	var built_count: int = GameManager.get_building_count_by_type(building_name)
	var max_allowed: int = GameManager.get_max_building_count_for_th(building_name, th_lv)
	if built_count >= max_allowed:
		GameManager.purchase_failed.emit("Max %s (%d/%d) built for Town Hall Lv.%d!" % [building_name, built_count, max_allowed, th_lv])
		return

	var cost: int = int(BUILDING_COSTS.get(building_name, 0))
	if cost > 0 and not GameManager.spend_gold(cost):
		return

	var path: String = "res://Scenes/Buildings/" + building_name + ".tscn"
	if not ResourceLoader.exists(path):
		push_error("Could not find building scene: " + path)
		return
	var scene: PackedScene = load(path) as PackedScene

	if scene:
		close_shop()
		if not building_manager and get_parent():
			building_manager = get_parent().get_node_or_null("BuildingManager") as BuildingManager
		if building_manager:
			building_manager.start_placement(scene, cost)
	else:
		push_error("Could not load building scene: " + path)
