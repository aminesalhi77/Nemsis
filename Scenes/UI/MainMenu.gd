extends Control
class_name MainMenu

signal play_requested()

const MAIN_MENU_BG_PATH: String = "res://Assets/Environment/MainMenuBG.png"
const UIManagerScript = preload("res://UIManager.gd")

@onready var background_rect: TextureRect = $Background
@onready var title_label: Label = $CenterContainer/MenuPanel/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $CenterContainer/MenuPanel/VBoxContainer/SubtitleLabel
@onready var play_button: Button = $CenterContainer/MenuPanel/VBoxContainer/PlayButton

var _is_starting: bool = false
var _pulse_t: float = 0.0

func _ready() -> void:
	theme = UIManagerScript.create_mobile_theme()

	if background_rect:
		background_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		background_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		background_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if not background_rect.texture and ResourceLoader.exists(MAIN_MENU_BG_PATH):
			background_rect.texture = load(MAIN_MENU_BG_PATH) as Texture2D

	if title_label:
		title_label.add_theme_font_size_override("font_size", 54)
		title_label.add_theme_color_override("font_color", Color("ffd86b"))
		title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
		title_label.add_theme_constant_override("shadow_offset_x", 3)
		title_label.add_theme_constant_override("shadow_offset_y", 4)

	if subtitle_label:
		subtitle_label.add_theme_font_size_override("font_size", 18)
		subtitle_label.add_theme_color_override("font_color", Color("9ef7ff"))

	if play_button:
		_style_play_button(play_button)
		if not play_button.pressed.is_connected(_on_play_pressed):
			play_button.pressed.connect(_on_play_pressed)

func _process(delta: float) -> void:
	_pulse_t += delta * 1.1
	if background_rect:
		background_rect.pivot_offset = size * 0.5
		var z: float = 1.04 + sin(_pulse_t) * 0.025
		background_rect.scale = Vector2(z, z)

func _style_play_button(btn: Button) -> void:
	btn.custom_minimum_size = Vector2(260, 62)
	btn.add_theme_font_size_override("font_size", 24)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("1b4f8c")
	sb.border_color = Color("ffd86b")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 10
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0

	var sb_hover := sb.duplicate() as StyleBoxFlat
	sb_hover.bg_color = Color("286ec2")
	sb_hover.border_color = Color("fff0a8")

	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("focus", sb_hover)

func _on_play_pressed() -> void:
	if _is_starting:
		return
	_is_starting = true
	if play_button:
		play_button.disabled = true
	if AudioManager:
		AudioManager.play_sfx("victory")

	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tw.finished

	play_requested.emit()
	var main_node: Node = get_node_or_null("/root/Main")
	if main_node and main_node.has_method("go_to_base"):
		main_node.go_to_base()
