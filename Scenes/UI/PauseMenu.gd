extends CanvasLayer
class_name PauseMenu

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const SETTINGS_SCENE_PATH: String = "res://Scenes/UI/SettingsMenu.tscn"
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")

@onready var center_container: Control = get_node_or_null("CenterContainer") as Control
@onready var resume_button: Button = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/ResumeButton") as Button
@onready var settings_button: Button = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/SettingsButton") as Button
@onready var main_menu_button: Button = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/MainMenuButton") as Button

var _child_settings: Node = null

func _ready() -> void:
	name = "PauseMenu"
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	layer = 100
	get_tree().paused = true
	if center_container:
		center_container.theme = UIManagerScript.create_mobile_theme()
		center_container.mouse_filter = Control.MOUSE_FILTER_STOP
	var dimmer: ColorRect = get_node_or_null("Dimmer") as ColorRect
	if dimmer:
		dimmer.mouse_filter = Control.MOUSE_FILTER_STOP

	if resume_button:
		resume_button.pressed.connect(_on_resume_pressed)
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)
	var pause_panel: Control = get_node_or_null("CenterContainer/PanelContainer") as Control
	if pause_panel:
		UIResponsiveScript.fit_panel(pause_panel, Vector2(420, 320), 20.0)
		get_viewport().size_changed.connect(func():
			if is_instance_valid(pause_panel):
				UIResponsiveScript.fit_panel(pause_panel, Vector2(420, 320), 20.0)
		)

func _exit_tree() -> void:
	if get_tree() and get_tree().paused:
		get_tree().paused = false

func _on_resume_pressed() -> void:
	get_tree().paused = false
	queue_free()

func _on_settings_pressed() -> void:
	if _child_settings and is_instance_valid(_child_settings):
		return
	if not ResourceLoader.exists(SETTINGS_SCENE_PATH):
		return
	var scene: PackedScene = load(SETTINGS_SCENE_PATH) as PackedScene
	if scene:
		_child_settings = scene.instantiate()
		add_child(_child_settings)

func _on_main_menu_pressed() -> void:
	ConfirmDialogScript.prompt(self, "Return to the Main Menu? Your sanctuary progress will be saved automatically.", func():
		if SaveManager:
			SaveManager.save_game()
		get_tree().paused = false
		var main_node: Node = get_node_or_null("/root/Main")
		queue_free()
		if main_node and main_node.has_method("go_to_main_menu"):
			main_node.go_to_main_menu(true)
	)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _child_settings and is_instance_valid(_child_settings):
			return
		_on_resume_pressed()
		get_viewport().set_input_as_handled()
