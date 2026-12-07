extends Node2D
class_name CombatAuraNode

var rarity_color: Color = Color(1, 1, 1, 0)
var is_active_turn: bool = false
var is_mana_full: bool = false
var is_defeated: bool = false
var _t: float = 0.0

func _process(delta: float) -> void:
	_t += delta * 3.8
	queue_redraw()

func _draw() -> void:
	if is_defeated:
		return

	var pulse: float = 0.72 + 0.28 * sin(_t)

	# 1. Rarity Aura Glow (Rare = Cyan, Epic = Purple, Legendary = Gold)
	if rarity_color.a > 0.05:
		var fill_col := Color(rarity_color.r, rarity_color.g, rarity_color.b, 0.22 * pulse)
		var ring_col := Color(rarity_color.r, rarity_color.g, rarity_color.b, 0.85 * pulse)
		_draw_filled_ellipse(Vector2(0, 74), Vector2(98.0, 34.0), fill_col)
		_draw_ellipse_outline(Vector2(0, 74), Vector2(102.0, 36.0), ring_col, 4.0)

	# 2. Full Mana (100/100) Ultimate Ready Cyan-Gold Aura!
	if is_mana_full:
		var mana_pulse: float = 0.65 + 0.35 * cos(_t * 1.8)
		_draw_ellipse_outline(Vector2(0, 74), Vector2(122.0, 44.0), Color(0.25, 0.98, 1.0, 0.95 * mana_pulse), 5.0)
		_draw_filled_ellipse(Vector2(0, 0), Vector2(78.0, 105.0), Color(0.25, 0.95, 1.0, 0.16 * mana_pulse))

	# 3. Active Turn Spotlight Ring & Overhead Chevron Indicator
	if is_active_turn:
		_draw_ellipse_outline(Vector2(0, 74), Vector2(138.0, 50.0), Color("ffd86b"), 6.0)
		var bob: float = sin(_t * 2.0) * 10.0
		var arrow := PackedVector2Array([
			Vector2(0.0, -145.0 + bob),
			Vector2(-24.0, -182.0 + bob),
			Vector2(24.0, -182.0 + bob)
		])
		draw_colored_polygon(arrow, Color("ffd86b"))

func _draw_filled_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(28):
		var ang: float = (TAU * float(i)) / 28.0
		pts.append(center + Vector2(cos(ang) * radii.x, sin(ang) * radii.y))
	draw_colored_polygon(pts, col)

func _draw_ellipse_outline(center: Vector2, radii: Vector2, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in range(33):
		var ang: float = (TAU * float(i)) / 32.0
		pts.append(center + Vector2(cos(ang) * radii.x, sin(ang) * radii.y))
	draw_polyline(pts, col, width, true)
