extends Control
class_name GeneRadarView
## Original seven-gene radar; chart direction is attacker → defender.
const OUTER: Color = Color("ff7259")
const INNER: Color = Color("ffc45e")
const COLORS: Array[Color] = [Color("dc5a42"), Color("9a794e"), Color("4eabe5"), Color("64c3cc"), Color("e3d179"), Color("a278ce"), Color("e995cc")]

func _ready() -> void:
	custom_minimum_size = Vector2(320, 280)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var names: Array = GeneMatchups.CHART.data.get("genes", [])
	if names.size() != 7:
		return
	var center := size * 0.5
	var radius: float = minf(size.x * 0.36, size.y * 0.38)
	var points: Array[Vector2] = []
	for i in range(names.size()):
		var angle: float = -PI * 0.5 + TAU * float(i) / float(names.size())
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	# One-step clockwise arrows give +50%; two-step arrows give +25%.
	for i in range(names.size()):
		_draw_arrow(points[i], points[(i + 1) % names.size()], center, OUTER)
		_draw_arrow(points[i], points[(i + 2) % names.size()], center, INNER)
	var font: Font = ThemeDB.fallback_font
	for i in range(names.size()):
		var pos: Vector2 = points[i]
		draw_circle(pos, 25, Color("101a29"))
		draw_arc(pos, 24, 0, TAU, 32, COLORS[i], 3.0, true)
		var label: String = str(names[i])
		var width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, pos + Vector2(-width * 0.5, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

func _draw_arrow(start: Vector2, end: Vector2, center: Vector2, color: Color) -> void:
	# Inset endpoints to leave the gene nodes legible.
	var a := center + (start - center) * 0.78
	var b := center + (end - center) * 0.78
	var direction: Vector2 = (b - a).normalized()
	var side := Vector2(-direction.y, direction.x)
	draw_line(a, b, color, 2.0, true)
	draw_colored_polygon(PackedVector2Array([b, b - direction * 9.0 + side * 4.0, b - direction * 9.0 - side * 4.0]), color)
