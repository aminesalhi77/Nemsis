extends Control
## A layered reference-sheet card. Coordinates are proportions of the whole
## frame, so the same scene works at different viewport sizes.

const KIT := "res://Assets/UI/ShopKit/"
const FRAME_PATHS := {
	"Common": "UI_Card_Frame_Common.png",
	"Rare": "UI_Card_Frame_Rare.png",
	"Epic": "UI_Card_Frame_Epic.png",
	"Legendary": "UI_Card_Frame_Legendary.png",
}

var rarity_label: Label
var art_region: Control
var slot_left: Label
var slot_right: Label
var title_label: Label
var subtitle_label: Label
var action: TextureButton
var action_label: Label
var idle_button: Button
var flex_button: Button


func _zone(node: Control, left: float, top: float, right: float, bottom: float) -> void:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.anchor_left = left
	node.anchor_top = top
	node.anchor_right = right
	node.anchor_bottom = bottom
	node.offset_left = 0
	node.offset_top = 0
	node.offset_right = 0
	node.offset_bottom = 0


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("fff1ce"))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _texture(path: String) -> Texture2D:
	return load(KIT + path) as Texture2D


func _button(label: String, texture_file: String) -> Button:
	var button := Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("fff1ce"))
	var style := StyleBoxTexture.new()
	style.texture = _texture(texture_file)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_disabled_color", Color("c0b4b8"))
	return button


func configure(rarity: String, name_text: String, subtitle: String, art_path: String = "") -> void:
	var frame := TextureRect.new()
	frame.texture = _texture(str(FRAME_PATHS.get(rarity, FRAME_PATHS["Common"])))
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_zone(frame, 0.0, 0.0, 1.0, 1.0)

	rarity_label = _label(rarity.to_upper(), 18)
	add_child(rarity_label)
	_zone(rarity_label, 0.22, 0.035, 0.78, 0.11)

	# The reference frames are opaque. The art is deliberately above the
	# painting, constrained to the rectangular interior of its arch.
	art_region = Control.new()
	art_region.clip_contents = true
	art_region.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art_region)
	_zone(art_region, 0.19, 0.19, 0.81, 0.60)
	if not art_path.is_empty() and ResourceLoader.exists(art_path):
		var art := TextureRect.new()
		art.texture = load(art_path) as Texture2D
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_region.add_child(art)
		_zone(art, 0.0, 0.0, 1.0, 1.0)

	slot_left = _label("", 14)
	add_child(slot_left)
	_zone(slot_left, 0.12, 0.665, 0.47, 0.72)
	slot_right = _label("", 14)
	add_child(slot_right)
	_zone(slot_right, 0.53, 0.665, 0.88, 0.72)
	title_label = _label(name_text, 21)
	add_child(title_label)
	_zone(title_label, 0.10, 0.72, 0.90, 0.795)
	subtitle_label = _label(subtitle, 14)
	subtitle_label.add_theme_color_override("font_color", Color("d5c4d9"))
	add_child(subtitle_label)
	_zone(subtitle_label, 0.10, 0.79, 0.90, 0.85)

	action = TextureButton.new()
	action.texture_normal = _texture("UI_Button_Green_Normal.png")
	action.texture_pressed = _texture("UI_Button_Green_Pressed.png")
	action.texture_disabled = _texture("UI_Button_Stone_Normal.png")
	action.ignore_texture_size = true
	action.stretch_mode = TextureButton.STRETCH_SCALE
	action.focus_mode = Control.FOCUS_NONE
	add_child(action)
	_zone(action, 0.23, 0.905, 0.77, 0.982)
	action_label = _label("", 15)
	action.add_child(action_label)
	_zone(action_label, 0.03, 0.0, 0.97, 1.0)


func use_gold_action() -> void:
	action.texture_normal = load("res://Assets/UI/Currency/Gold_N_Button_Normal.png") as Texture2D
	action.texture_pressed = load("res://Assets/UI/Currency/Gold_N_Button_Pressed.png") as Texture2D
	action_label.add_theme_color_override("font_color", Color("fff1ce"))


func use_gem_action() -> void:
	var icon := TextureRect.new()
	icon.texture = load("res://Assets/UI/Theme/UI_Gem_Icon.png") as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action.add_child(icon)
	_zone(icon, 0.05, 0.12, 0.23, 0.88)
	_zone(action_label, 0.24, 0.0, 0.97, 1.0)


func set_preview_controls(on_idle: Callable, on_flex: Callable) -> void:
	idle_button = _button("IDLE", "UI_Button_Small_Dark_Normal.png")
	flex_button = _button("FLEX", "UI_Button_Gold.png")
	add_child(idle_button)
	add_child(flex_button)
	_zone(idle_button, 0.12, 0.85, 0.47, 0.90)
	_zone(flex_button, 0.53, 0.85, 0.88, 0.90)
	idle_button.pressed.connect(on_idle)
	flex_button.pressed.connect(on_flex)
