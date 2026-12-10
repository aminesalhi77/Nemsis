extends Button
## A native focusable/toggleable filter, not a painted sample label.
const SKIN := "res://Assets/UI/ReferenceSkin/"
var gene_name: String = ""
var accent := Color("f4ce84")
var _rim: Texture2D
var _glyph: Texture2D
var _compact: bool = false
var _caption: Label

func configure(value: String, color: Color) -> void:
	gene_name = value
	accent = color
	custom_minimum_size = Vector2(76, 92)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	toggle_mode = true
	_rim = load(SKIN + "Gene_Rim_" + ("All" if value.is_empty() else value) + ".png")
	if not value.is_empty(): _glyph = load(SKIN + "Gene_Glyph_" + value + ".png")
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	toggled.connect(func(_on: bool) -> void: queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	var caption := Label.new()
	caption.text = "GENES" if value.is_empty() else value.to_upper()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.position = Vector2(0, 73)
	caption.size = Vector2(76, 19)
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_color", accent.lightened(0.25))
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	_caption = caption

func set_compact(value: bool) -> void:
	_compact = value
	custom_minimum_size = Vector2(56, 64) if value else Vector2(76, 92)
	_caption.position = Vector2(0, 50 if value else 73)
	_caption.size = Vector2(custom_minimum_size.x, 14 if value else 19)
	_caption.add_theme_font_size_override("font_size", 10 if value else 11)
	queue_redraw()

func _draw() -> void:
	if _compact: draw_set_transform(Vector2(1, 0), 0, Vector2.ONE * 0.72)
	var center := Vector2(38, 36)
	var selected: bool = button_pressed or is_hovered() or has_focus()
	draw_circle(center, 31, Color("172331"))
	draw_circle(center, 26, accent.darkened(0.78 if not selected else 0.55))
	if _rim: draw_texture_rect(_rim, Rect2(2, 0, 72, 72), false)
	if selected: draw_arc(center, 35, 0, TAU, 64, accent, 2, true)
	if _glyph:
		draw_texture_rect(_glyph, Rect2(16, 20, 44, 32), false)
	else:
		draw_string(get_theme_font("font"), Vector2(23, 42), "ALL", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, accent)
