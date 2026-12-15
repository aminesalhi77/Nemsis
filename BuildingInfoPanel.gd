extends PanelContainer
class_name BuildingInfoPanel

const UIManagerScript = preload("res://UIManager.gd")
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")

@onready var name_label: Label = get_node_or_null("VBoxContainer/HeaderRow/NameLabel") as Label
@onready var close_button: Button = get_node_or_null("VBoxContainer/HeaderRow/CloseButton") as Button
@onready var level_label: Label = get_node_or_null("VBoxContainer/LevelLabel") as Label
@onready var income_label: Label = get_node_or_null("VBoxContainer/IncomeLabel") as Label
@onready var storage_label: Label = get_node_or_null("VBoxContainer/StorageLabel") as Label
@onready var collect_button: Button = get_node_or_null("VBoxContainer/CollectButton") as Button
@onready var open_lab_button: Button = get_node_or_null("VBoxContainer/OpenLabButton") as Button
@onready var upgrade_button: Button = get_node_or_null("VBoxContainer/UpgradeButton") as Button
@onready var rush_button: Button = get_node_or_null("VBoxContainer/RushButton") as Button
@onready var move_button: Button = get_node_or_null("VBoxContainer/MoveButton") as Button
@onready var clear_obstacle_button: Button = get_node_or_null("VBoxContainer/ClearObstacleButton") as Button

var repair_button: Button
var building_manager: BuildingManager
var current_building: Building = null
var current_obstacle: Obstacle = null
var storage_progress_bar: TextureProgressBar = null
var _habitat_scroller: ScrollContainer = null
var _habitat_controls: VBoxContainer = null
var _habitat_mutant_choice: OptionButton = null
var _habitat_assign_button: Button = null
var _habitat_corner_buttons: Array[Button] = []
var _larva_scroller: ScrollContainer
var _larva_choice: OptionButton
var _larva_add: Button
var _larva_buttons: Array[Button] = []
var _larva_refresh_elapsed := 0.0
var _detail_scroller: ScrollContainer
var _details_panel: PanelContainer
var _manage_tile: VBoxContainer
var _store_tile: VBoxContainer
var _action_tiles: Dictionary = {}
var _action_sources: VBoxContainer
var _details_open := false
var _layout_size := Vector2(1920, 1080)
var _layout_nav_height := 80.0
var _dock_tween: Tween


func _ready() -> void:
	theme = UIManagerScript.create_mobile_theme()
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not name_label:
		name_label = get_node_or_null("VBoxContainer/NameLabel") as Label
	var vb: VBoxContainer = get_node_or_null("VBoxContainer") as VBoxContainer
	if vb and storage_label and not storage_progress_bar:
		storage_progress_bar = UIManagerScript.create_texture_progress_bar(
			UIManagerScript.UI_HP_BAR_BG_PATH,
			UIManagerScript.UI_HP_BAR_FILL_PATH,
			Vector2(0, 12),
			200.0,
			0.0
		)
		vb.add_child(storage_progress_bar)
		vb.move_child(storage_progress_bar, storage_label.get_index() + 1)
	if not rush_button and vb:
		rush_button = Button.new()
		rush_button.name = "RushButton"
		rush_button.visible = false
		vb.add_child(rush_button)
		if upgrade_button:
			vb.move_child(rush_button, upgrade_button.get_index() + 1)

	if vb:
		repair_button = Button.new()
		repair_button.name = "RepairButton"
		repair_button.visible = false
		repair_button.pressed.connect(_on_repair_button_pressed)
		vb.add_child(repair_button)
		_build_habitat_controls(vb)
		_build_larva_controls(vb)
		_build_action_dock(vb)
	if close_button:
		# Tapping the world outside the actions closes the dock.
		close_button.hide()
	if collect_button:
		collect_button.pressed.connect(_on_collect_button_pressed)
		_style_accent_button(collect_button, Color("1d6b38"), Color("278c4a"), Color("ffd86b"))
	if open_lab_button:
		open_lab_button.pressed.connect(_on_open_lab_pressed)
	if rush_button:
		rush_button.pressed.connect(_on_rush_button_pressed)
		_style_accent_button(rush_button, Color("4a1f6e"), Color("682c99"), Color("5ce1e6"))
	if upgrade_button:
		upgrade_button.pressed.connect(_on_upgrade_button_pressed)
	if move_button:
		move_button.pressed.connect(_on_move_button_pressed)
	if clear_obstacle_button:
		clear_obstacle_button.pressed.connect(_on_clear_obstacle_pressed)
	hide()

func _process(delta: float) -> void:
	if not visible or not current_building or not is_instance_valid(current_building):
		return
	if current_building.is_upgrading:
		_refresh_ui()
	elif current_building.has_method("try_add_larva"):
		_larva_refresh_elapsed += delta
		if _larva_refresh_elapsed >= 1.0:
			_larva_refresh_elapsed = 0.0
			_refresh_larva_controls(false)

# Keep the original action handlers and detailed controls; tiles are only a
# presentation layer over the same enabled/visible state and signals.
func _build_action_dock(vb: VBoxContainer) -> void:
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var header: HBoxContainer = vb.get_node_or_null("HeaderRow") as HBoxContainer
	if header:
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if name_label:
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_color_override("font_color", Color("ffe4a1"))
		name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		name_label.add_theme_constant_override("shadow_offset_y", 2)
	_action_sources = VBoxContainer.new()
	_action_sources.name = "ActionSources"
	_action_sources.hide()
	vb.add_child(_action_sources)
	var sources: Array[Button] = [collect_button, open_lab_button, upgrade_button, rush_button, move_button, clear_obstacle_button, repair_button]
	for source in sources:
		if source:
			source.reparent(_action_sources)
	_details_panel = PanelContainer.new()
	_details_panel.name = "DetailsPanel"
	_details_panel.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(12.0, 10.0))
	_details_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_details_panel)
	_detail_scroller = ScrollContainer.new()
	_detail_scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details_panel.add_child(_detail_scroller)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroller.add_child(details)
	for control in [level_label, income_label, storage_label, storage_progress_bar, _habitat_scroller, _larva_scroller]:
		if control:
			control.reparent(details)
	_details_panel.hide()
	var scroll := ScrollContainer.new()
	scroll.name = "ActionsScroller"
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	scroll.custom_minimum_size = Vector2(0, 148)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var grid := GridContainer.new()
	grid.name = "ActionGrid"
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 10)
	center.add_child(grid)
	var info := _new_action_tile("Info", "Info")
	(info.get_node("Diamond") as TextureButton).pressed.connect(_toggle_details)
	grid.add_child(info)
	_manage_tile = _new_action_tile("Manage", "Manage")
	(_manage_tile.get_node("Diamond") as TextureButton).pressed.connect(_on_manage_pressed)
	grid.add_child(_manage_tile)
	var icons := ["CollectGold", "Breeding", "Upgrade", "FinishNow", "Move", "Remove", "Upgrade"]
	for i in range(sources.size()):
		var source: Button = sources[i]
		if not source:
			continue
		var tile := _new_action_tile("", icons[i])
		(tile.get_node("Diamond") as TextureButton).pressed.connect(_activate_action.bind(source))
		grid.add_child(tile)
		_action_tiles[source] = tile
	_store_tile = _new_action_tile("Store", "Move")
	var store_icon := _store_tile.get_node("Diamond/Icon") as TextureRect
	store_icon.texture = load("res://Assets/UI/Navigation/Inventory.svg") as Texture2D
	(_store_tile.get_node("Diamond") as TextureButton).pressed.connect(_on_store_pressed)
	grid.add_child(_store_tile)

func _new_action_tile(label: String, icon_name: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(120, 140)
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var button := TextureButton.new()
	button.name = "Diamond"
	button.custom_minimum_size = Vector2(120, 94)
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.texture_normal = load("res://Assets/UI/BuildingActions/EmptyDiamond.png") as Texture2D
	box.add_child(button)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = load("res://Assets/UI/BuildingActions/%s.png" % icon_name) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	icon.offset_left = -23
	icon.offset_right = 23
	icon.offset_top = -23
	icon.offset_bottom = 23
	var text := Label.new()
	text.name = "ActionLabel"
	text.text = label
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(120, 43)
	text.add_theme_font_size_override("font_size", 13)
	text.add_theme_color_override("font_color", Color("fff2d4"))
	text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	text.add_theme_constant_override("shadow_offset_y", 2)
	box.add_child(text)
	return box

func _activate_action(source: Button) -> void:
	if is_instance_valid(source) and source.visible and not source.disabled:
		source.pressed.emit()

func _sync_action_tiles() -> void:
	if _store_tile:
		_store_tile.visible = is_instance_valid(current_building)
		if _store_tile.visible:
			var manager := _get_building_manager()
			var result: Dictionary = manager.storage_preflight(current_building) if manager else {"ok": false, "reason": "Storage unavailable."}
			var store_button := _store_tile.get_node("Diamond") as TextureButton
			store_button.disabled = not result.get("ok", false)
			store_button.modulate = Color.WHITE if not store_button.disabled else Color(0.55, 0.55, 0.55, 0.8)
			store_button.tooltip_text = "Store in inventory" if not store_button.disabled else str(result.get("reason", "Unavailable"))
	var can_manage: bool = current_building != null and (current_building.has_method("try_assign_mutant") or current_building.has_method("try_add_larva"))
	_manage_tile.visible = can_manage
	if can_manage:
		var larva: bool = current_building.has_method("try_add_larva")
		var manage_icon: TextureRect = _manage_tile.get_node("Diamond/Icon") as TextureRect
		manage_icon.texture = load("res://Assets/UI/BuildingActions/%s.png" % ("Incubate" if larva else "Manage")) as Texture2D
		(_manage_tile.get_node("ActionLabel") as Label).text = "Add larva" if larva else "Manage mutants"
	for source in _action_tiles:
		var tile: VBoxContainer = _action_tiles[source]
		var button: TextureButton = tile.get_node("Diamond") as TextureButton
		var label: Label = tile.get_node("ActionLabel") as Label
		tile.visible = source.visible
		button.disabled = source.disabled
		button.modulate = Color(0.55, 0.55, 0.55, 0.8) if source.disabled else Color.WHITE
		button.tooltip_text = source.text
		label.text = source.text
		if source == move_button:
			label.text = "Move"
		elif source == open_lab_button and current_building:
			var breeding: bool = current_building.has_method("start_breeding")
			label.text = "Breed" if breeding else "Splice DNA"
			var icon: TextureRect = button.get_node("Icon") as TextureRect
			icon.texture = load("res://Assets/UI/BuildingActions/%s.png" % ("Breeding" if breeding else "Splicer")) as Texture2D

func _on_manage_pressed() -> void:
	if is_instance_valid(current_building) and current_building.has_method("try_add_larva"):
		_on_larva_add_pressed()
	else:
		_toggle_details()

func _toggle_details() -> void:
	_details_open = not _details_open
	_details_panel.visible = _details_open
	_layout_dock()

func layout_for_viewport(viewport_size: Vector2, nav_height: float) -> void:
	_layout_size = viewport_size
	_layout_nav_height = nav_height
	_layout_dock()

func _layout_dock() -> void:
	var width: float = minf(1000.0, maxf(160.0, _layout_size.x - 200.0))
	var available: float = maxf(200.0, _layout_size.y - _layout_nav_height - 50.0)
	var height: float = minf(available, 380.0 if _details_open else 195.0)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -width * 0.5
	offset_right = width * 0.5
	offset_bottom = -_layout_nav_height - 20.0
	offset_top = offset_bottom - height

func _style_accent_button(btn: Button, bg: Color, hover_bg: Color, border: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = hover_bg
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("focus", sb_hover)

func open_panel(building_node: Building) -> void:
	if not building_node:
		return
	_disconnect_current_building()
	current_obstacle = null
	current_building = building_node
	if not current_building.storage_changed.is_connected(_on_building_storage_changed):
		current_building.storage_changed.connect(_on_building_storage_changed)
	if not current_building.upgraded.is_connected(_on_building_upgraded):
		current_building.upgraded.connect(_on_building_upgraded)
	_details_open = false
	_details_panel.hide()
	_refresh_ui()
	_layout_dock()
	_show_dock()

func open_obstacle_panel(obstacle_node: Obstacle) -> void:
	if not obstacle_node:
		return
	_disconnect_current_building()
	current_building = null
	current_obstacle = obstacle_node
	_details_open = false
	_details_panel.hide()
	_refresh_obstacle_ui()
	_layout_dock()
	_show_dock()

func _show_dock() -> void:
	if _dock_tween and _dock_tween.is_valid():
		_dock_tween.kill()
	show()
	modulate.a = 1.0
	if SettingsManager.menu_fx:
		modulate.a = 0.0
		_dock_tween = create_tween()
		_dock_tween.tween_property(self, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func close_panel() -> void:
	if AudioManager and visible:
		AudioManager.play_button_click()
	_disconnect_current_building()
	current_building = null
	current_obstacle = null
	if _dock_tween and _dock_tween.is_valid():
		_dock_tween.kill()
	if visible and SettingsManager.menu_fx:
		_dock_tween = create_tween()
		_dock_tween.tween_property(self, "modulate:a", 0.0, 0.14)
		_dock_tween.tween_callback(hide)
	else:
		hide()

func _disconnect_current_building() -> void:
	if current_building and is_instance_valid(current_building):
		if current_building.storage_changed.is_connected(_on_building_storage_changed):
			current_building.storage_changed.disconnect(_on_building_storage_changed)
		if current_building.upgraded.is_connected(_on_building_upgraded):
			current_building.upgraded.disconnect(_on_building_upgraded)

func _on_building_storage_changed(_stored: int, _max_cap: int) -> void:
	if visible and current_building:
		_refresh_ui()

func _on_building_upgraded(_b: Building, _lv: int) -> void:
	if visible and current_building:
		_refresh_ui()

func _refresh_ui() -> void:
	if not current_building or not is_instance_valid(current_building):
		close_panel()
		return

	if name_label:
		name_label.text = current_building.building_name

	level_label.visible = true
	if current_building.building_name == "CityPath":
		level_label.text = "Path decoration · 1 cell"
	elif current_building.is_decoration:
		level_label.text = "Decoration (+%d Style Score)" % current_building.style_bonus
	else:
		level_label.text = "Level: %d/%d  |  Footprint: %dx%d" % [
			current_building.current_level,
			current_building.max_level,
			current_building.grid_size.x,
			current_building.grid_size.y
		]

	_refresh_habitat_controls()
	_refresh_larva_controls()
	var income: int = current_building.get_income_per_tick()
	var vault_bonus: int = current_building.get_vault_capacity_bonus()
	income_label.visible = true
	if current_building.has_method("try_assign_mutant"):
		income_label.text = "%s habitat · capacity %d" % [str(current_building.get("habitat_gene")), mini(4, current_building.current_level + 1)]
	elif current_building.building_name == "LarvaMachine":
		income_label.text = "Incubation chambers: %d" % current_building.current_level
	elif current_building.has_method("start_breeding"):
		income_label.text = "Two-parent breeding · upgraded levels improve rarity odds"
	elif vault_bonus > 0 and income == 0:
		income_label.text = "Vault Capacity: +%d Max Gold" % vault_bonus
	elif current_building.building_name == "CityPath":
		income_label.text = "Connect path tiles to decorate your city."
	elif current_building.is_decoration:
		income_label.text = "Boosts Sanctuary Gold Yield!"
	else:
		var eff_income: int = maxi(1, int(round(float(income) * GameManager.gold_generation_multiplier))) if income > 0 else 0
		income_label.text = "Generates: %d Gold / tick" % eff_income

	storage_label.visible = current_building.max_storage > 0
	if storage_progress_bar:
		storage_progress_bar.visible = current_building.max_storage > 0
	if current_building.max_storage > 0:
		storage_label.text = "Stored Gold: %d / %d" % [current_building.stored_gold, current_building.max_storage]
		if storage_progress_bar:
			var is_mana: bool = current_building.building_name.to_lower().find("mana") >= 0 or current_building.building_name.to_lower().find("crystal") >= 0
			var fill_p: String = UIManagerScript.UI_MANA_BAR_FILL_PATH if is_mana else UIManagerScript.UI_HP_BAR_FILL_PATH
			var bg_p: String = UIManagerScript.UI_MANA_BAR_BG_PATH if is_mana else UIManagerScript.UI_HP_BAR_BG_PATH
			if ResourceLoader.exists(bg_p):
				storage_progress_bar.texture_under = load(bg_p) as Texture2D
			if ResourceLoader.exists(fill_p):
				storage_progress_bar.texture_progress = load(fill_p) as Texture2D
			storage_progress_bar.max_value = float(maxi(1, current_building.max_storage))
			storage_progress_bar.value = float(current_building.stored_gold)

	if repair_button:
		repair_button.visible = current_building.building_name.to_lower().replace(" ", "") == "goldmine" and current_building.maintenance_condition < 100
		repair_button.disabled = current_building.is_upgrading
		repair_button.text = "Repair free (%d%% condition)" % current_building.maintenance_condition
	if collect_button:
		collect_button.visible = current_building.stored_gold > 0
		if current_building.stored_gold > 0:
			collect_button.text = "Collect Gold (+%d)" % current_building.stored_gold

	if open_lab_button:
		open_lab_button.visible = current_building.is_dna_splicer() or current_building.has_method("start_breeding")
		open_lab_button.text = "Open Breeding Station" if current_building.has_method("start_breeding") else "Open DNA Splicer"

	move_button.visible = true
	move_button.text = "Move (Press 'R' to Rotate)"
	if clear_obstacle_button:
		clear_obstacle_button.visible = current_building.building_name == "CityPath"
		if clear_obstacle_button.visible:
			clear_obstacle_button.disabled = false
			clear_obstacle_button.text = "Remove Path"

	if current_building.is_decoration or current_building.max_level <= 1:
		upgrade_button.visible = false
		if rush_button:
			rush_button.visible = false
	elif current_building.is_upgrading:
		upgrade_button.visible = true
		upgrade_button.disabled = true
		upgrade_button.text = "Upgrading... (%s)" % Building.format_seconds(current_building.upgrade_time_remaining)
		if rush_button:
			rush_button.visible = true
			rush_button.disabled = false
			rush_button.text = "Finish Now (%d Gems)" % current_building.get_rush_gem_cost()
	elif current_building.current_level >= current_building.max_level:
		upgrade_button.visible = true
		upgrade_button.text = "Max Level"
		upgrade_button.disabled = true
		if rush_button:
			rush_button.visible = false
	else:
		upgrade_button.visible = true
		var th_capped: bool = (
			not current_building.is_town_hall()
			and GameManager.has_placed_town_hall()
			and current_building.current_level >= GameManager.get_town_hall_level()
		)
		if th_capped:
			upgrade_button.disabled = true
			upgrade_button.text = "Requires Town Hall Lv.%d" % (current_building.current_level + 1)
		else:
			var dur_txt: String = "1m" if current_building.current_level == 1 else "5m"
			upgrade_button.text = "Upgrade (%dG | %s)" % [current_building.upgrade_cost, dur_txt]
			upgrade_button.disabled = false
		if rush_button:
			rush_button.visible = false

	_sync_action_tiles()

func _refresh_obstacle_ui() -> void:
	if _habitat_scroller:
		_habitat_scroller.visible = false
	if _larva_scroller:
		_larva_scroller.visible = false
	if not current_obstacle or not is_instance_valid(current_obstacle):
		close_panel()
		return

	if name_label:
		name_label.text = current_obstacle.get_display_name()

	level_label.visible = true
	level_label.text = "Natural Sanctuary Obstacle"

	income_label.visible = true
	income_label.text = "Blocks tile %s from construction." % str(current_obstacle.grid_position)

	storage_label.visible = false
	if storage_progress_bar:
		storage_progress_bar.visible = false
	if repair_button:
		repair_button.visible = false
	if collect_button:
		collect_button.visible = false
	if open_lab_button:
		open_lab_button.visible = false
	upgrade_button.visible = false
	if rush_button:
		rush_button.visible = false
	move_button.visible = false

	if clear_obstacle_button:
		clear_obstacle_button.visible = true
		clear_obstacle_button.disabled = false
		clear_obstacle_button.text = "Clear Obstacle (%d Gold)" % current_obstacle.clear_cost

	_sync_action_tiles()

func _on_repair_button_pressed() -> void:
	if is_instance_valid(current_building):
		current_building.repair_maintenance()
		_refresh_ui()

func _on_collect_button_pressed() -> void:
	if not current_building or not is_instance_valid(current_building):
		return

	var amount: int = current_building.collect_stored_gold()
	if amount > 0:
		pivot_offset = size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(self, "scale", Vector2(1.05, 1.05), 0.08)
		tw.tween_property(self, "scale", Vector2.ONE, 0.12)
	_refresh_ui()

func _on_open_lab_pressed() -> void:
	if not current_building:
		return
	if AudioManager:
		AudioManager.play_button_click()
	if current_building.has_method("start_breeding"):
		var station: Building = current_building
		var canvas: Node = get_parent()
		if not canvas or canvas.has_node("BreederSelectionMenu"):
			return
		var scene: PackedScene = load("res://Scenes/UI/BreederSelectionMenu.tscn") as PackedScene
		if not scene:
			return
		var menu: Variant = scene.instantiate()
		canvas.add_child(menu)
		var controller: Node = menu.get_node_or_null("BreederMenuController")
		if not controller or not controller.call("attach_station", station):
			menu.queue_free()
			return
		menu.close_requested.connect(menu.queue_free)
		close_panel()
		return
	var bm: BuildingManager = _get_building_manager()
	if bm and bm.world_map:
		var splicer_ui: Node = bm.world_map.get_node_or_null("DNASplicerUI")
		if splicer_ui and splicer_ui.has_method("open_splicer"):
			var b_ref: Building = current_building
			close_panel()
			splicer_ui.open_splicer(b_ref)

func _on_upgrade_button_pressed() -> void:
	if not current_building or not is_instance_valid(current_building):
		return
	var b_ref: Building = current_building
	var u_cost: int = b_ref.upgrade_cost
	if u_cost >= 400:
		ConfirmDialogScript.prompt(self, "Spend %d Gold to upgrade %s to Lv.%d?" % [u_cost, b_ref.building_name, b_ref.current_level + 1], func():
			if is_instance_valid(b_ref) and b_ref.start_timed_upgrade():
				_refresh_ui()
		)
	elif b_ref.start_timed_upgrade():
		_refresh_ui()

func _on_rush_button_pressed() -> void:
	if not current_building or not is_instance_valid(current_building):
		return
	var b_ref: Building = current_building
	var gem_cost: int = b_ref.get_rush_gem_cost()
	ConfirmDialogScript.prompt(self, "Spend %d Gems to instantly finish upgrading %s?" % [gem_cost, b_ref.building_name], func():
		if is_instance_valid(b_ref) and b_ref.rush_upgrade_with_gems():
			if AudioManager:
				AudioManager.play_sfx("victory")
			_refresh_ui()
	)

func _on_move_button_pressed() -> void:
	var target_building: Building = current_building
	close_panel()

	var bm: BuildingManager = _get_building_manager()
	if bm and target_building:
		bm.pick_up_building(target_building)

func _on_clear_obstacle_pressed() -> void:
	if is_instance_valid(current_building) and current_building.building_name == "CityPath":
		var manager: BuildingManager = _get_building_manager()
		if manager and manager.remove_city_path(current_building):
			close_panel()
		else:
			GameManager.purchase_failed.emit("Could not save path removal.")
		return
	if not current_obstacle or not is_instance_valid(current_obstacle):
		close_panel()
		return

	if GameManager.spend_gold(current_obstacle.clear_cost):
		if AudioManager:
			AudioManager.play_building_place()
		var obs: Obstacle = current_obstacle
		close_panel()
		obs.clear_obstacle()

func _get_building_manager() -> BuildingManager:
	if building_manager:
		return building_manager
	var panel_parent: Node = get_parent()
	if panel_parent:
		building_manager = panel_parent.get_node_or_null("../BuildingManager") as BuildingManager
	return building_manager

# Habitat controls are hidden for every other building and obstacle. These
# operate on owned UIDs; the habitat performs the final validation and save.
func _build_habitat_controls(container: VBoxContainer) -> void:
	_habitat_scroller = ScrollContainer.new()
	_habitat_scroller.name = "HabitatScroller"
	_habitat_scroller.custom_minimum_size = Vector2(0, 130)
	_habitat_scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_habitat_scroller.visible = false
	container.add_child(_habitat_scroller)
	_habitat_controls = VBoxContainer.new()
	_habitat_controls.name = "HabitatControls"
	_habitat_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_habitat_scroller.add_child(_habitat_controls)
	_habitat_mutant_choice = OptionButton.new()
	_habitat_controls.add_child(_habitat_mutant_choice)
	_habitat_assign_button = Button.new()
	_habitat_assign_button.text = "Place mutant"
	_habitat_assign_button.pressed.connect(_on_habitat_assign_pressed)
	_habitat_controls.add_child(_habitat_assign_button)
	for i in range(4):
		var button := Button.new()
		button.pressed.connect(_on_habitat_remove_pressed.bind(i))
		_habitat_controls.add_child(button)
		_habitat_corner_buttons.append(button)

func _refresh_habitat_controls() -> void:
	if not _habitat_controls:
		return
	var enabled: bool = current_building != null and current_building.has_method("try_assign_mutant")
	_habitat_scroller.visible = enabled
	if not enabled:
		return
	var previous_uid := ""
	if _habitat_mutant_choice.selected >= 0:
		previous_uid = str(_habitat_mutant_choice.get_item_metadata(_habitat_mutant_choice.selected))
	_habitat_mutant_choice.clear()
	_habitat_mutant_choice.add_item("Select a compatible mutant")
	_habitat_mutant_choice.set_item_metadata(0, "")
	var habitat_gene := str(current_building.get("habitat_gene"))
	for mutant in GameManager.owned_mutants:
		if not mutant is Dictionary:
			continue
		var uid := str(mutant.get("uid", ""))
		var genes: Variant = mutant.get("genes")
		if uid.is_empty() or not genes is Array or habitat_gene not in genes:
			continue
		var index: int = _habitat_mutant_choice.item_count
		_habitat_mutant_choice.add_item("%s · %s" % [str(mutant.get("name", "Mutant")), uid])
		_habitat_mutant_choice.set_item_metadata(index, uid)
		if uid == previous_uid:
			_habitat_mutant_choice.select(index)
	var slots: Variant = current_building.get("habitat_slots")
	var valid: bool = slots is Array and slots.size() == 4 and not bool(current_building.get("_metadata_read_only"))
	_habitat_assign_button.disabled = not valid
	for i in range(_habitat_corner_buttons.size()):
		var button: Button = _habitat_corner_buttons[i]
		if not valid or not slots[i] is String:
			button.text = "Corner %d: unavailable" % (i + 1)
			button.disabled = true
		elif slots[i].is_empty():
			button.text = "Corner %d: empty" % (i + 1)
			button.disabled = true
		else:
			var label := str(slots[i])
			for mutant in GameManager.owned_mutants:
				if mutant is Dictionary and str(mutant.get("uid", "")) == slots[i]:
					label = str(mutant.get("name", label))
					break
			button.text = "Remove %s (corner %d)" % [label, i + 1]
			button.disabled = false

func _on_habitat_assign_pressed() -> void:
	if not current_building or not current_building.has_method("try_assign_mutant") or _habitat_mutant_choice.selected < 0:
		return
	var uid: String = str(_habitat_mutant_choice.get_item_metadata(_habitat_mutant_choice.selected))
	if uid.is_empty():
		return
	var result: Dictionary = current_building.call("try_assign_mutant", uid)
	if not result.get("ok", false):
		GameManager.purchase_failed.emit("Could not assign mutant: %s" % str(result.get("reason", "unknown")))
	elif not result.get("primary_written", false):
		GameManager.purchase_failed.emit("Warning: primary save failed; only the backup may contain this assignment.")
	_refresh_ui()

func _on_habitat_remove_pressed(corner: int) -> void:
	if not current_building or not current_building.has_method("try_remove_mutant"):
		return
	var result: Dictionary = current_building.call("try_remove_mutant", corner)
	if not result.get("ok", false):
		GameManager.purchase_failed.emit("Could not remove mutant: %s" % str(result.get("reason", "unknown")))
	elif not result.get("primary_written", false):
		GameManager.purchase_failed.emit("Warning: primary save failed; only the backup may contain this change.")
	_refresh_ui()


func _build_larva_controls(container: VBoxContainer) -> void:
	_larva_scroller = ScrollContainer.new()
	_larva_scroller.custom_minimum_size = Vector2(0, 150)
	_larva_scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_larva_scroller.visible = false
	container.add_child(_larva_scroller)
	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_larva_scroller.add_child(controls)
	_larva_choice = OptionButton.new()
	_larva_choice.visible = false
	controls.add_child(_larva_choice)
	_larva_add = Button.new()
	_larva_add.text = "Add larva"
	_larva_add.pressed.connect(_on_larva_add_pressed)
	controls.add_child(_larva_add)
	for i in range(3):
		var button := Button.new()
		button.pressed.connect(_on_larva_collect_pressed.bind(i))
		controls.add_child(button)
		_larva_buttons.append(button)

func _refresh_larva_controls(rebuild_choices: bool = true) -> void:
	if not _larva_scroller:
		return
	var enabled: bool = current_building != null and current_building.has_method("try_add_larva")
	_larva_scroller.visible = enabled
	if not enabled:
		return
	if rebuild_choices:
		var selected_id := ""
		if _larva_choice.selected >= 0:
			selected_id = str(_larva_choice.get_item_metadata(_larva_choice.selected))
		_larva_choice.clear()
		_larva_choice.add_item("Select larva from inventory")
		_larva_choice.set_item_metadata(0, "")
		for key in GameManager.inventory:
			var item := str(key)
			if not item.begins_with("larva:") or GameManager.get_inventory_count(item) <= 0:
				continue
			var identity := item.trim_prefix("larva:")
			var tpl: Dictionary = GameManager.mutant_catalog.get(identity, {})
			if tpl.is_empty():
				continue
			var index: int = _larva_choice.item_count
			_larva_choice.add_item("%s ×%d" % [str(tpl.get("name", identity)), GameManager.get_inventory_count(item)])
			_larva_choice.set_item_metadata(index, identity)
			if identity == selected_id:
				_larva_choice.select(index)
	var slots: Variant = current_building.get("larva_slots")
	var valid: bool = slots is Array and slots.size() == 3 and not bool(current_building.get("_larva_read_only"))
	_larva_add.disabled = not valid
	for i in range(3):
		var button: Button = _larva_buttons[i]
		button.visible = i < current_building.current_level
		button.disabled = true
		if not valid:
			button.text = "Chamber %d: unavailable" % (i + 1)
		elif slots[i].is_empty():
			button.text = "Chamber %d: empty" % (i + 1)
		else:
			var slot: Dictionary = slots[i]
			var tpl: Dictionary = GameManager.mutant_catalog.get(str(slot.get("id", "")), {})
			var label := str(tpl.get("name", slot.get("id", "Larva")))
			var remaining: int = maxi(0, int(slot.get("ready_at", 0)) - int(Time.get_unix_time_from_system()))
			if remaining > 0:
				button.text = "%s · %s" % [label, Building.format_seconds(remaining)]
			else:
				button.text = "Collect %s" % label
				button.disabled = false

func _larva_result(result: Dictionary) -> void:
	if not result.get("ok", false):
		GameManager.purchase_failed.emit("Larva machine: %s" % str(result.get("reason", "unknown error")))
	elif not result.get("primary_written", false):
		GameManager.purchase_failed.emit("Warning: primary save failed; only the backup may contain this change.")
	_refresh_ui()

func _on_larva_add_pressed() -> void:
	if not is_instance_valid(current_building) or not current_building.has_method("try_add_larva"):
		return
	var ui := get_parent()
	if ui and ui.has_method("open_inventory"):
		ui.call("open_inventory", "LARVAE", current_building)

func _on_larva_collect_pressed(index: int) -> void:
	if current_building and current_building.has_method("try_collect_larva"):
		_larva_result(current_building.call("try_collect_larva", index))

func _on_store_pressed() -> void:
	var manager := _get_building_manager()
	if not manager or not is_instance_valid(current_building):
		return
	var result: Dictionary = manager.store_building(current_building)
	if result.get("ok", false):
		close_panel()
		if not result.get("primary_written", false):
			GameManager.purchase_failed.emit("Stored on the backup save; the primary save needs attention.")
	else:
		GameManager.purchase_failed.emit(str(result.get("reason", "Could not store building.")))
		_refresh_ui()
