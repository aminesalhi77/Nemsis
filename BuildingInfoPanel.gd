extends PanelContainer
class_name BuildingInfoPanel

const UIManagerScript = preload("res://UIManager.gd")

@onready var name_label: Label = $VBoxContainer/NameLabel
@onready var level_label: Label = $VBoxContainer/LevelLabel
@onready var income_label: Label = $VBoxContainer/IncomeLabel
@onready var upgrade_button: Button = $VBoxContainer/UpgradeButton
@onready var move_button: Button = $VBoxContainer/MoveButton

var building_manager: BuildingManager
var current_building: Building = null

func _ready() -> void:
	theme = UIManagerScript.create_mobile_theme()
	upgrade_button.pressed.connect(_on_upgrade_button_pressed)
	move_button.pressed.connect(_on_move_button_pressed)
	hide()

func open_panel(building_node: Building) -> void:
	if not building_node:
		return
	current_building = building_node
	_refresh_ui()
	show()

func _refresh_ui() -> void:
	if not current_building:
		return

	name_label.text = current_building.building_name
	level_label.text = "Level: %d/%d" % [current_building.current_level, current_building.max_level]

	var income: int = int(current_building.building_data.get("income", 0))
	income_label.text = "Income: %d per tick" % income

	if current_building.current_level >= current_building.max_level:
		upgrade_button.text = "Max Level"
		upgrade_button.disabled = true
	else:
		upgrade_button.text = "Upgrade (%d Gold)" % current_building.upgrade_cost
		upgrade_button.disabled = false

func _on_upgrade_button_pressed() -> void:
	if not current_building:
		return

	if current_building.current_level >= current_building.max_level:
		upgrade_button.disabled = true
		return

	if GameManager.spend_gold(current_building.upgrade_cost):
		current_building.upgrade_building()
		_refresh_ui()

func _on_move_button_pressed() -> void:
	var target_building: Building = current_building
	hide()
	current_building = null

	var bm: BuildingManager = _get_building_manager()
	if bm and target_building:
		bm.pick_up_building(target_building)

func _get_building_manager() -> BuildingManager:
	if building_manager:
		return building_manager
	var panel_parent: Node = get_parent()
	if panel_parent:
		building_manager = panel_parent.get_node_or_null("../BuildingManager") as BuildingManager
	return building_manager
