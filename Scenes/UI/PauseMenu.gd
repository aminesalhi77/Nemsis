extends CanvasLayer
class_name PauseMenu

const SETTINGS_SCENE_PATH: String = "res://Scenes/UI/SettingsMenu.tscn"
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")

@onready var resume_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ResumeButton
@onready var settings_button: Button = $CenterContainer/PanelContainer/VBoxContainer/SettingsButton
@onready var main_menu_button: Button = $CenterContainer/PanelContainer/VBoxContainer/MainMenuButton

var _child_settings: Node = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	layer = 100
	get_tree().paused = true

	if resume_button:
		resume_button.pressed.connect(_on_resume_pressed)
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)
	if main_menu_button:
		main_menu_button.pressed.connect(_on_main_menu_pressed)

func _exit_tree() -> void:
	if get_tree() and get_tree().paused:
		get_tree().paused = false

func _on_resume_pressed() -> void:
	get_tree().paused = false
	queue_free()

func _on_settings_pressed() -> void:
	if _child_settings and is_instance_valid(_child_settings):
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
