extends CanvasLayer
class_name CombatResultScreen

const UIManagerScript = preload("res://UIManager.gd")

signal return_to_base_requested()
signal replay_requested()

@export var is_victory: bool = true

@onready var center_container: Control = get_node_or_null("CenterContainer") as Control
@onready var title_label: Label = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/TitleLabel") as Label
@onready var loot_label: Label = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/LootLabel") as Label
@onready var replay_button: Button = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/ButtonsRow/ReplayButton") as Button
@onready var return_button: Button = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/ButtonsRow/ReturnButton") as Button

func _ready() -> void:
	layer = 35
	if center_container:
		center_container.theme = UIManagerScript.create_mobile_theme()
		center_container.mouse_filter = Control.MOUSE_FILTER_STOP
	if replay_button:
		replay_button.pressed.connect(func(): replay_requested.emit())
	if return_button:
		return_button.pressed.connect(func(): return_to_base_requested.emit())

func configure_result(victory: bool, summary_text: String) -> void:
	is_victory = victory
	if title_label:
		title_label.text = "VICTORY" if victory else "DEFEAT"
		title_label.add_theme_color_override("font_color", Color("ffd86b") if victory else Color("ff6b6b"))
	if loot_label:
		loot_label.text = summary_text
