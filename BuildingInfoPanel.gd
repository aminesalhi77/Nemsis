extends PanelContainer
class_name BuildingInfoPanel

const UIManagerScript = preload("res://UIManager.gd")

@onready var name_label: Label = get_node_or_null("VBoxContainer/HeaderRow/NameLabel") as Label
@onready var close_button: Button = get_node_or_null("VBoxContainer/HeaderRow/CloseButton") as Button
@onready var level_label: Label = $VBoxContainer/LevelLabel
@onready var income_label: Label = $VBoxContainer/IncomeLabel
@onready var storage_label: Label = $VBoxContainer/StorageLabel
@onready var collect_button: Button = $VBoxContainer/CollectButton
@onready var open_lab_button: Button = $VBoxContainer/OpenLabButton
@onready var upgrade_button: Button = $VBoxContainer/UpgradeButton
@onready var move_button: Button = $VBoxContainer/MoveButton
@onready var clear_obstacle_button: Button = $VBoxContainer/ClearObstacleButton

var building_manager: BuildingManager
var current_building: Building = null
var current_obstacle: Obstacle = null

func _ready() -> void:
	theme = UIManagerScript.create_mobile_theme()
	if not name_label:
		name_label = get_node_or_null("VBoxContainer/NameLabel") as Label

	if close_button:
		close_button.pressed.connect(close_panel)
	if collect_button:
		collect_button.pressed.connect(_on_collect_button_pressed)
		_style_gold_collect_button(collect_button)
	if open_lab_button:
		open_lab_button.pressed.connect(_on_open_lab_pressed)
	upgrade_button.pressed.connect(_on_upgrade_button_pressed)
	move_button.pressed.connect(_on_move_button_pressed)
	if clear_obstacle_button:
		clear_obstacle_button.pressed.connect(_on_clear_obstacle_pressed)
	hide()

func _style_gold_collect_button(btn: Button) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1d6b38")
	sb.border_color = Color("ffd86b")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color("278c4a")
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
	_refresh_ui()
	show()

func open_obstacle_panel(obstacle_node: Obstacle) -> void:
	if not obstacle_node:
		return
	_disconnect_current_building()
	current_building = null
	current_obstacle = obstacle_node
	_refresh_obstacle_ui()
	show()

func close_panel() -> void:
	_disconnect_current_building()
	current_building = null
	current_obstacle = null
	hide()

func _disconnect_current_building() -> void:
	if current_building and is_instance_valid(current_building):
		if current_building.storage_changed.is_connected(_on_building_storage_changed):
			current_building.storage_changed.disconnect(_on_building_storage_changed)

func _on_building_storage_changed(_stored: int, _max_cap: int) -> void:
	if visible and current_building:
		_refresh_ui()

func _refresh_ui() -> void:
	if not current_building or not is_instance_valid(current_building):
		close_panel()
		return

	if name_label:
		name_label.text = current_building.building_name

	level_label.visible = true
	level_label.text = "Level: %d/%d" % [current_building.current_level, current_building.max_level]

	var income: int = current_building.get_income_per_tick()
	var eff_income: int = maxi(1, int(round(float(income) * GameManager.gold_generation_multiplier))) if income > 0 else 0
	income_label.visible = true
	income_label.text = "Generates: %d Gold / tick" % eff_income

	storage_label.visible = true
	storage_label.text = "Stored Gold: %d / %d" % [current_building.stored_gold, current_building.max_storage]

	if collect_button:
		collect_button.visible = current_building.stored_gold > 0
		if current_building.stored_gold > 0:
			collect_button.text = "Collect Gold (+%d)" % current_building.stored_gold

	if open_lab_button:
		open_lab_button.visible = current_building.is_dna_splicer()

	upgrade_button.visible = true
	move_button.visible = true
	if clear_obstacle_button:
		clear_obstacle_button.visible = false

	if current_building.current_level >= current_building.max_level:
		upgrade_button.text = "Max Level"
		upgrade_button.disabled = true
	else:
		upgrade_button.text = "Upgrade (%d Gold)" % current_building.upgrade_cost
		upgrade_button.disabled = false

func _refresh_obstacle_ui() -> void:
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
	if collect_button:
		collect_button.visible = false
	if open_lab_button:
		open_lab_button.visible = false
	upgrade_button.visible = false
	move_button.visible = false

	if clear_obstacle_button:
		clear_obstacle_button.visible = true
		clear_obstacle_button.disabled = false
		clear_obstacle_button.text = "Clear Obstacle (%d Gold)" % current_obstacle.clear_cost

func _on_collect_button_pressed() -> void:
	if not current_building or not is_instance_valid(current_building):
		return

	var amount: int = current_building.collect_stored_gold()
	if amount > 0:
		# Visual pop feedback on panel
		pivot_offset = size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(self, "scale", Vector2(1.05, 1.05), 0.08)
		tw.tween_property(self, "scale", Vector2.ONE, 0.12)
	_refresh_ui()

func _on_open_lab_pressed() -> void:
	if not current_building:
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

	if current_building.current_level >= current_building.max_level:
		upgrade_button.disabled = true
		return

	if GameManager.spend_gold(current_building.upgrade_cost):
		current_building.upgrade_building()
		_refresh_ui()

func _on_move_button_pressed() -> void:
	var target_building: Building = current_building
	close_panel()

	var bm: BuildingManager = _get_building_manager()
	if bm and target_building:
		bm.pick_up_building(target_building)

func _on_clear_obstacle_pressed() -> void:
	if not current_obstacle or not is_instance_valid(current_obstacle):
		close_panel()
		return

	if GameManager.spend_gold(current_obstacle.clear_cost):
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
