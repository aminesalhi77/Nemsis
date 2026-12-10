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
	# Since CombatSpriteAnimator aligns character feet directly to FighterSlotRoot (0,0),
	# ground rings render cleanly around (0, -4) right beneath the mutant's feet!
	var ground_center := Vector2(0.0, -4.0)

	_draw_filled_ellipse(Vector2(0, -1), Vector2(38, 9), Color(0.01, 0.015, 0.025, 0.42))

	# 1. Rarity Aura Glow (Rare = Cyan, Epic = Purple, Legendary = Gold)
	if rarity_color.a > 0.05:
		var fill_col := Color(rarity_color.r, rarity_color.g, rarity_color.b, 0.20 * pulse)
		var ring_col := Color(rarity_color.r, rarity_color.g, rarity_color.b, 0.42 * pulse)
		_draw_filled_ellipse(ground_center, Vector2(40.0, 10.0), fill_col)
		_draw_ellipse_outline(ground_center, Vector2(44.0, 12.0), ring_col, 1.5)

	# 2. Full Mana (100/100) Ultimate Ready Cyan Aura!
	if is_mana_full:
		var mana_pulse: float = 0.65 + 0.35 * cos(_t * 1.8)
		_draw_ellipse_outline(ground_center, Vector2(48.0, 14.0), Color(0.23, 0.51, 0.96, 0.65 * mana_pulse), 2.0)
		_draw_filled_ellipse(Vector2(0.0, -90.0), Vector2(68.0, 88.0), Color(0.25, 0.85, 1.0, 0.05 * mana_pulse))

	# 3. Active Turn Ground Spotlight Ring ONLY (Turn Indicator Arrow is managed exclusively by CombatScene!)
	if is_active_turn:
		_draw_ellipse_outline(ground_center, Vector2(52.0, 16.0), Color("FFD86B"), 2.5)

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
