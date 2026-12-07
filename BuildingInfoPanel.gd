extends PanelContainer
class_name BuildingInfoPanel

@onready var name_label: Label = $VBoxContainer/NameLabel
@onready var income_label: Label = $VBoxContainer/IncomeLabel
@onready var move_button: Button = $MoveButton

var building_manager: BuildingManager

var current_building: Building = null

func _ready() -> void:
	move_button.pressed.connect(_on_move_button_pressed)
	hide()

func open_panel(building_node: Building) -> void:
	current_building = building_node
	name_label.text = building_node.building_name
	var income: int = 0
	if building_node.building_data.has("income"):
		income = int(building_node.building_data["income"])
	income_label.text = "Income: %d per tick" % income
	show()

func _on_move_button_pressed() -> void:
	hide()
	current_building = null
	var bm = _get_building_manager()
	if bm and current_building:
		bm.pick_up_building(current_building)

func _get_building_manager() -> BuildingManager:
	if building_manager:
		return building_manager
	var panel_parent = get_parent()
	if panel_parent:
		building_manager = panel_parent.get_node_or_null("../BuildingManager") as BuildingManager
	return building_manager
