extends Control
class_name MainMenu

signal play_requested()

const MAIN_MENU_BG_PATH: String = "res://Assets/UI/MainMenuBG.png"
const SETTINGS_SCENE_PATH: String = "res://Scenes/UI/SettingsMenu.tscn"
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")

@onready var background_rect: TextureRect = $Background
@onready var title_label: Label = $CenterContainer/VBoxContainer/TitleLabel
@onready var play_button: Button = $CenterContainer/VBoxContainer/PlayButton
@onready var settings_button: Button = $CenterContainer/VBoxContainer/SettingsButton
@onready var credits_button: Button = $CenterContainer/VBoxContainer/CreditsButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton
@onready var credits_overlay: Control = $CreditsOverlay
@onready var close_credits_button: Button = $CreditsOverlay/CenterContainer/PanelContainer/VBoxContainer/CloseCreditsButton

var _is_starting: bool = false
var _pan_tween: Tween = null

func _ready() -> void:
	if background_rect:
		background_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if not background_rect.texture and ResourceLoader.exists(MAIN_MENU_BG_PATH):
			background_rect.texture = load(MAIN_MENU_BG_PATH) as Texture2D
		_start_slow_pan_tween()

	if title_label:
		title_label.add_theme_font_size_override("font_size", 58)
		title_label.add_theme_color_override("font_color", Color("ffd86b"))
		title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.94))
		title_label.add_theme_constant_override("shadow_offset_x", 3)
		title_label.add_theme_constant_override("shadow_offset_y", 5)

	if play_button:
		play_button.pressed.connect(_on_play_pressed)
	if settings_button:
		settings_button.pressed.connect(_on_settings_pressed)
	if credits_button:
		credits_button.pressed.connect(_on_credits_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)
	if close_credits_button:
		close_credits_button.pressed.connect(func(): credits_overlay.visible = false)

func _start_slow_pan_tween() -> void:
	if not background_rect:
		return
	await get_tree().process_frame
	background_rect.pivot_offset = size * 0.5
	background_rect.scale = Vector2(1.09, 1.09)
	background_rect.position = Vector2(-18.0, -8.0)

	if _pan_tween and _pan_tween.is_valid():
		_pan_tween.kill()
	_pan_tween = create_tween().set_loops()
	_pan_tween.tween_property(background_rect, "position", Vector2(18.0, 8.0), 8.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pan_tween.tween_property(background_rect, "position", Vector2(-18.0, -8.0), 8.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_play_pressed() -> void:
	if _is_starting:
		return
	_is_starting = true
	if play_button:
		play_button.disabled = true
	play_requested.emit()

	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_base"):
		main_node.go_to_base()

func _on_settings_pressed() -> void:
	var scene: PackedScene = load(SETTINGS_SCENE_PATH) as PackedScene
	if scene:
		add_child(scene.instantiate())

func _on_credits_pressed() -> void:
	if credits_overlay:
		credits_overlay.visible = true

func _on_quit_pressed() -> void:
	ConfirmDialogScript.prompt(self, "Are you sure you want to quit Nemsis?", func():
		if SaveManager:
			SaveManager.save_game()
		get_tree().quit()
	)
