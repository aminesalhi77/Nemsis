extends CanvasLayer
class_name SettingsMenu

const UIManagerScript = preload("res://UIManager.gd")

signal closed()

@onready var center_container: Control = get_node_or_null("CenterContainer") as Control
@onready var master_slider: HSlider = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/MasterRow/MasterSlider") as HSlider
@onready var master_val_lbl: Label = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/MasterRow/MasterValue") as Label
@onready var sfx_slider: HSlider = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/SFXRow/SFXSlider") as HSlider
@onready var sfx_val_lbl: Label = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/SFXRow/SFXValue") as Label
@onready var back_button: Button = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/BackButton") as Button

func _ready() -> void:
	name = "SettingsMenu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110
	if center_container:
		center_container.theme = UIManagerScript.create_mobile_theme()
		center_container.mouse_filter = Control.MOUSE_FILTER_STOP
	var dimmer: ColorRect = get_node_or_null("Dimmer") as ColorRect
	if dimmer:
		dimmer.mouse_filter = Control.MOUSE_FILTER_STOP

	var m_val: float = AudioManager.master_volume_linear if AudioManager else 0.85
	var s_val: float = AudioManager.sfx_volume_linear if AudioManager else 0.85

	if master_slider:
		master_slider.value = m_val * 100.0
		master_slider.value_changed.connect(_on_master_changed)
	if sfx_slider:
		sfx_slider.value = s_val * 100.0
		sfx_slider.value_changed.connect(_on_sfx_changed)
	if back_button:
		back_button.pressed.connect(_on_back_pressed)

	_update_labels()

func _update_labels() -> void:
	if master_val_lbl and master_slider:
		master_val_lbl.text = "%d%%" % int(round(master_slider.value))
	if sfx_val_lbl and sfx_slider:
		sfx_val_lbl.text = "%d%%" % int(round(sfx_slider.value))

func _on_master_changed(val: float) -> void:
	_update_labels()
	if AudioManager:
		AudioManager.set_master_volume_linear(val / 100.0, true)
	else:
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, val / 100.0)))

func _on_sfx_changed(val: float) -> void:
	_update_labels()
	if AudioManager:
		AudioManager.set_sfx_volume_linear(val / 100.0, true)
	else:
		var bus_idx: int = AudioServer.get_bus_index("SFX")
		if bus_idx >= 0:
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(0.0001, val / 100.0)))

func _on_back_pressed() -> void:
	if AudioManager:
		AudioManager.save_audio_settings()
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
