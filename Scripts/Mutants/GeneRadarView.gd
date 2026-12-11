extends Control
class_name GeneRadarView
## Seven-gene adaptation of the selected dark-metal chart. Arrow direction is
## always the attacking gene to the target's FIRST gene.
const OUTER: Color = Color("f06b61")
const INNER: Color = Color("d5a84f")
const ICONS: Dictionary = {
	"Pyro": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Pyro.png"),
	"Terra": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Terra.png"),
	"Aqua": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Aqua.png"),
	"Mecha": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Mecha.png"),
	"Aether": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Aether.png"),
	"Umbra": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Umbra.png"),
	"Prism": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Prism.png"),
}

func _ready() -> void:
	custom_minimum_size = Vector2(320, 320)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var names: Array = GeneMatchups.CHART.data.get("genes", [])
	if names.size() != 7:
		return
	var center := size * 0.5
	var radius: float = minf(size.x, size.y) * 0.34
	var points: Array[Vector2] = []
	var frame := PackedVector2Array()
	var frame_inner := PackedVector2Array()
	for i in range(names.size()):
		var angle: float = -PI * 0.5 + TAU * float(i) / float(names.size())
		var direction := Vector2(cos(angle), sin(angle))
		points.append(center + direction * radius)
		frame.append(center + direction * (radius + 38.0))
		frame_inner.append(center + direction * (radius + 31.0))
	# Beveled seven-sided frame, adapted from the six-socket reference.
	draw_colored_polygon(frame, Color("35434a"))
	draw_polyline(_closed(frame), Color("090e12"), 4.0, true)
	draw_colored_polygon(frame_inner, Color("11191c"))
	draw_polyline(_closed(frame_inner), Color("b49a61"), 2.0, true)
	# The one-step (+50%) and two-step (+25%) relationships come from
	# GeneMatchups, not from the six-gene illustration.
	for i in range(names.size()):
		for step in [1, 2]:
			var target: int = (i + step) % names.size()
			var mult: float = GeneMatchups.multiplier(str(names[i]), str(names[target]))
			if is_equal_approx(mult, 1.5) or is_equal_approx(mult, 1.25):
				_draw_arrow(points[i], points[target], OUTER if is_equal_approx(mult, 1.5) else INNER, 28.0)
	var font: Font = ThemeDB.fallback_font
	for i in range(names.size()):
		var pos: Vector2 = points[i]
		draw_circle(pos + Vector2(0, 2), 28, Color("080d10"))
		draw_circle(pos, 26, Color("978152"))
		draw_circle(pos, 23, Color("27353b"))
		draw_circle(pos, 20, Color("10191e"))
		var texture: Texture2D = ICONS.get(str(names[i])) as Texture2D
		if texture:
			draw_texture_rect(texture, Rect2(pos - Vector2(18, 18), Vector2(36, 36)), false)
		var label: String = str(names[i])
		var width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var outward: Vector2 = (pos - center).normalized()
		var label_pos: Vector2 = pos + outward * 38.0 + Vector2(-width * 0.5, 4.0)
		draw_string_outline(font, label_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color("0b1114"))
		draw_string(font, label_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("f6e7bc"))

func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var result := points.duplicate()
	if not result.is_empty():
		result.append(result[0])
	return result

func _draw_arrow(start: Vector2, end: Vector2, color: Color, inset: float) -> void:
	var direction: Vector2 = (end - start).normalized()
	var a: Vector2 = start + direction * inset
	var b: Vector2 = end - direction * inset
	var side := Vector2(-direction.y, direction.x)
	draw_line(a, b, Color("0b1114"), 6.0, true)
	draw_line(a, b, color, 3.0, true)
	draw_colored_polygon(PackedVector2Array([b, b - direction * 10.0 + side * 5.0, b - direction * 10.0 - side * 5.0]), color)
