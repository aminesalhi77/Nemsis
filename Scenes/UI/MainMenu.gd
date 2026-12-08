extends Control
class_name MainMenu

signal play_requested()

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")
const MAIN_MENU_BG_PATH: String = "res://Assets/UI/MainMenuBG.png"
const SETTINGS_SCENE_PATH: String = "res://Scenes/UI/SettingsMenu.tscn"
const ConfirmDialogScript = preload("res://Scenes/UI/ConfirmationDialog.gd")

@onready var background_rect: TextureRect = get_node_or_null("Background") as TextureRect
@onready var title_label: Label = get_node_or_null("CenterContainer/VBoxContainer/TitleLabel") as Label
@onready var logo_art: TextureRect = get_node_or_null("CenterContainer/VBoxContainer/LogoArt") as TextureRect
@onready var play_button: Button = get_node_or_null("CenterContainer/VBoxContainer/PlayButton") as Button
@onready var settings_button: Button = get_node_or_null("CenterContainer/VBoxContainer/SettingsButton") as Button
@onready var credits_button: Button = get_node_or_null("CenterContainer/VBoxContainer/CreditsButton") as Button
@onready var quit_button: Button = get_node_or_null("CenterContainer/VBoxContainer/QuitButton") as Button
@onready var credits_overlay: Control = get_node_or_null("CreditsOverlay") as Control
@onready var close_credits_button: Button = get_node_or_null("CreditsOverlay/CenterContainer/PanelContainer/VBoxContainer/CloseCreditsButton") as Button

var _is_starting: bool = false
var _pan_tween: Tween = null

func _ready() -> void:
	theme = UIManagerScript.create_mobile_theme()
	if background_rect:
		background_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if not background_rect.texture and ResourceLoader.exists(MAIN_MENU_BG_PATH):
			background_rect.texture = load(MAIN_MENU_BG_PATH) as Texture2D
		_start_slow_pan_tween()

	_apply_logo()
	if title_label:
		# 58px is authored for 720p; shrink on short/portrait-ish viewports.
		var title_px: int = 58 if UIResponsiveScript.is_wide() else 40
		title_label.add_theme_font_size_override("font_size", title_px)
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
		UIManagerScript.style_close_button(close_credits_button, Vector2(180, 44), "Close Credits")
		close_credits_button.pressed.connect(func(): credits_overlay.visible = false)
	if credits_overlay:
		var credits_panel: Control = credits_overlay.get_node_or_null("CenterContainer/PanelContainer") as Control
		if credits_panel:
			UIResponsiveScript.fit_panel(credits_panel, Vector2(620, 420), 18.0)

## Painted NEMSIS wordmark when available, plain text label otherwise.
func _apply_logo() -> void:
	if logo_art == null:
		return
	if not ResourceLoader.exists(UIManagerScript.UI_LOGO_PATH):
		logo_art.visible = false
		return
	var tex: Texture2D = load(UIManagerScript.UI_LOGO_PATH) as Texture2D
	if tex == null:
		logo_art.visible = false
		return
	logo_art.texture = tex
	logo_art.visible = true
	if title_label:
		title_label.visible = false
	var width: float = minf(620.0, maxf(300.0, UIResponsiveScript.viewport_size().x * 0.52))
	logo_art.custom_minimum_size = Vector2(width, width * float(tex.get_height()) / maxf(1.0, float(tex.get_width())))
	# Gentle breathing glow so the title is not a static sticker.
	var tw: Tween = create_tween().set_loops()
	tw.tween_property(logo_art, "modulate", Color(1.08, 1.05, 1.12, 1.0), 2.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(logo_art, "modulate", Color.WHITE, 2.4).set_trans(Tween.TRANS_SINE)

func _start_slow_pan_tween() -> void:
	if not background_rect or not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree() or not background_rect:
		return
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
	if not ResourceLoader.exists(SETTINGS_SCENE_PATH):
		return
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
