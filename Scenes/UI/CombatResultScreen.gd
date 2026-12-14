extends CanvasLayer
class_name CombatResultScreen

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")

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
	_fit_results_panel()
	get_viewport().size_changed.connect(_fit_results_panel)
	if center_container:
		center_container.theme = UIManagerScript.create_mobile_theme()
		center_container.mouse_filter = Control.MOUSE_FILTER_STOP
	if replay_button:
		replay_button.pressed.connect(func(): replay_requested.emit())
	if return_button:
		return_button.pressed.connect(func(): return_to_base_requested.emit())

## Keeps the result card inside the viewport on every aspect ratio, and stacks the
## action buttons vertically when the screen is too narrow for both.
func _fit_results_panel() -> void:
	var panel: Control = get_node_or_null("CenterContainer/PanelContainer") as Control
	if panel == null:
		return
	var fitted: Vector2 = UIResponsiveScript.fit_panel(panel, Vector2(560, 330), 20.0)
	var narrow: bool = fitted.x < 470.0
	# The scene authors 195px buttons side by side. Two of those plus margins need
	# ~440px, so below that they stack instead of overflowing the card.
	if replay_button and return_button:
		replay_button.custom_minimum_size = Vector2(195.0, 52.0)
		return_button.custom_minimum_size = Vector2(195.0, 52.0)
		var row: Node = replay_button.get_parent()
		if narrow and row is HBoxContainer:
			var box: BoxContainer = VBoxContainer.new()
			var holder: Node = row.get_parent()
			var index: int = row.get_index()
			box.name = "ButtonsColumn"
			box.add_theme_constant_override("separation", 8)
			box.alignment = BoxContainer.ALIGNMENT_CENTER
			holder.add_child(box)
			holder.move_child(box, index)
			row.remove_child(replay_button)
			row.remove_child(return_button)
			box.add_child(replay_button)
			box.add_child(return_button)
			row.queue_free()

func configure_result(victory: bool, summary_text: String) -> void:
	is_victory = victory
	var dimmer: Control = get_node_or_null("Dimmer") as Control
	if dimmer:
		preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(dimmer, "result", 6 if victory else 7)
	if title_label:
		title_label.text = "VICTORY" if victory else "DEFEAT"
		title_label.add_theme_color_override("font_color", Color("ffd86b") if victory else Color("ff6b6b"))
	if loot_label:
		loot_label.text = summary_text
