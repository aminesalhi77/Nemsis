extends RefCounted
## Presentation-only components shared by the campaign map. They read catalog
## data but never select squads, mutate resources or award progression.
const Visuals = preload("res://Scripts/Mutants/MutantVisuals.gd")
const KEY_SHADER = preload("res://Scripts/Shaders/BlackKeyAlpha.gdshader")
const PANEL = preload("res://Assets/UI/ReferenceSkin/Panel_Navy.png")
const BUTTON_GOLD = preload("res://Assets/UI/ReferenceSkin/Button_Gold.png")
const BUTTON_BLUE = preload("res://Assets/UI/ReferenceSkin/Button_Blue.png")
const RARITY := {"Common": Color("9badbc"), "Rare": Color("70cbdc"), "Epic": Color("bd94ef"), "Legendary": Color("f3c774")}

static func panel() -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = PANEL
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_texture_margin(side, 16.0)
		box.set_content_margin(side, 14.0)
	return box

static func skin_button(button: Button, primary: bool = false) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxTexture.new()
		box.texture = BUTTON_GOLD if primary else BUTTON_BLUE
		box.set_texture_margin(SIDE_LEFT, 16)
		box.set_texture_margin(SIDE_RIGHT, 16)
		box.set_texture_margin(SIDE_TOP, 14)
		box.set_texture_margin(SIDE_BOTTOM, 14)
		box.set_content_margin_all(10)
		match state:
			"hover", "focus": box.modulate_color = Color(1.14, 1.12, 1.05)
			"pressed": box.modulate_color = Color(0.75, 0.72, 0.68)
			"disabled": box.modulate_color = Color(0.42, 0.44, 0.48, 0.8)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", Color("fff1ca"))
	button.add_theme_color_override("font_disabled_color", Color("9ca8b2"))
	button.add_theme_color_override("font_outline_color", Color("20180f"))
	button.add_theme_constant_override("outline_size", 2)

static func fighter_card(data: Dictionary, boss: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 0
	card.clip_contents = true
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.tooltip_text = str(data.get("name", "Unknown"))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.045, 0.065, 0.095, 0.96)
	box.border_color = Color("ef9956") if boss else RARITY.get(str(data.get("rarity", "Common")), Color("9badbc"))
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.set_content_margin_all(4)
	card.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	card.add_child(column)
	var portrait := TextureRect.new()
	portrait.texture = Visuals.portrait_for_data(data)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(0, 66)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key := ShaderMaterial.new()
	key.shader = KEY_SHADER
	portrait.material = key
	column.add_child(portrait)
	var title := Label.new()
	title.text = str(data.get("name", "Unknown"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color("f1e3c9"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "BOSS" if boss else str(data.get("rarity", "Common")).to_upper()
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	subtitle.clip_text = true
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.add_theme_color_override("font_color", box.border_color)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(subtitle)
	return card

static func reward_row(text: String, icon_path: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		var icon := TextureRect.new()
		icon.texture = load(icon_path) as Texture2D
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var text_label := Label.new()
	text_label.text = text
	text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("font_size", 14)
	text_label.add_theme_color_override("font_color", Color("e6e4de"))
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_label)
	return row
