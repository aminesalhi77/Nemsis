extends CanvasLayer
class_name CombatResultScreen

signal return_to_base_requested()
signal replay_requested()

@export var is_victory: bool = true

@onready var title_label: Label = $CenterContainer/PanelContainer/VBoxContainer/TitleLabel
@onready var loot_label: Label = $CenterContainer/PanelContainer/VBoxContainer/LootLabel
@onready var replay_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ButtonsRow/ReplayButton
@onready var return_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ButtonsRow/ReturnButton

func _ready() -> void:
	layer = 35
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
