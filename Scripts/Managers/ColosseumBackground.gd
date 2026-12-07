extends Control
class_name ColosseumBackground

var _pulse_time: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_pulse_time += delta * 2.2
	queue_redraw()

func _draw() -> void:
	var vp: Vector2 = size
	if vp.x <= 10.0 or vp.y <= 10.0:
		vp = Vector2(1152.0, 648.0)

	var cx: float = vp.x * 0.5
	var floor_y: float = vp.y * 0.52

	# 1. Deep Futuristic Void Sky & Upper Stadium Bowl
	draw_rect(Rect2(Vector2.ZERO, vp), Color("050914"))
	draw_rect(Rect2(Vector2(0, 0), Vector2(vp.x, floor_y)), Color("080f22"))

	# 2. Colosseum Tiered Grandstands & Neon Arches
	for tier in range(3):
		var ty: float = 95.0 + float(tier) * 58.0
		draw_line(Vector2(0, ty), Vector2(vp.x, ty), Color(0.14, 0.25, 0.48, 0.55), 3.0)

	var arch_count: int = 9
	var arch_spacing: float = vp.x / float(arch_count)
	var pulse: float = 0.65 + 0.35 * sin(_pulse_time)
	for i in range(arch_count + 1):
		var ax: float = float(i) * arch_spacing
		draw_rect(Rect2(Vector2(ax - 8.0, 60.0), Vector2(16.0, floor_y - 60.0)), Color("0c1730"))
		draw_line(Vector2(ax, 70.0), Vector2(ax, floor_y - 8.0), Color(0.0, 0.85, 1.0, 0.28 * pulse), 2.0)

	# 3. Overhead Arena Spotlights (Cyan Left vs Magenta Right — Mutants: Genetic Gladiators vibe!)
	var left_beam := PackedVector2Array([
		Vector2(vp.x * 0.22, 0.0),
		Vector2(vp.x * 0.14, floor_y + 180.0),
		Vector2(vp.x * 0.46, floor_y + 180.0)
	])
	draw_colored_polygon(left_beam, Color(0.08, 0.78, 1.0, 0.06 * pulse))

	var right_beam := PackedVector2Array([
		Vector2(vp.x * 0.78, 0.0),
		Vector2(vp.x * 0.54, floor_y + 180.0),
		Vector2(vp.x * 0.86, floor_y + 180.0)
	])
	draw_colored_polygon(right_beam, Color(1.0, 0.18, 0.58, 0.06 * pulse))

	# 4. Arena Combat Floor & Perspective Neon Grid
	var floor_rect := Rect2(Vector2(0.0, floor_y - 55.0), Vector2(vp.x, vp.y - (floor_y - 55.0)))
	draw_rect(floor_rect, Color("0a1326"))

	# Horizon neon separator
	draw_line(Vector2(0.0, floor_y - 55.0), Vector2(vp.x, floor_y - 55.0), Color(0.22, 0.90, 1.0, 0.70), 3.0)

	# Perspective floor radial lines
	for g in range(-6, 7):
		var top_x: float = cx + float(g) * 75.0
		var bot_x: float = cx + float(g) * 215.0
		draw_line(Vector2(top_x, floor_y - 55.0), Vector2(bot_x, vp.y), Color(0.15, 0.55, 0.85, 0.22), 1.5)

	# Horizontal floor depth lines
	for r in range(1, 6):
		var t: float = float(r) / 5.0
		var hy: float = lerpf(floor_y - 45.0, vp.y - 30.0, t * t)
		draw_line(Vector2(0.0, hy), Vector2(vp.x, hy), Color(0.18, 0.62, 0.95, 0.18), 1.5)

	# 5. Central Glowing Colosseum Energy Ring
	_draw_ellipse_ring(Vector2(cx, floor_y + 52.0), Vector2(275.0, 92.0), Color(0.0, 0.92, 1.0, 0.38 * pulse), 3.5)
	_draw_ellipse_ring(Vector2(cx, floor_y + 52.0), Vector2(215.0, 68.0), Color(0.95, 0.25, 0.72, 0.28 * pulse), 2.0)

func _draw_ellipse_ring(center: Vector2, radii: Vector2, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	var steps: int = 48
	for i in range(steps + 1):
		var ang: float = (TAU * float(i)) / float(steps)
		pts.append(center + Vector2(cos(ang) * radii.x, sin(ang) * radii.y))
	draw_polyline(pts, col, width, true)
