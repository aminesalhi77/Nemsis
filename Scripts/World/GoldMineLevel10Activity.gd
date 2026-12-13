extends Node2D
## Level 10's furnace, conveyors, vents and lower cutter, in source pixels.
const CUTTER: Texture2D = preload("res://Assets/Buildings/GoldMineSpace/Effects/Level10_Cutter.png")
const LIGHTS: Array[Rect2] = [
	Rect2(435, 301, 5, 15), Rect2(759, 341, 7, 9),
	Rect2(1028, 332, 5, 10), Rect2(910, 522, 4, 20),
]
const VENTS: Array[Vector2] = [Vector2(340, 147), Vector2(385, 121), Vector2(432, 94), Vector2(478, 67)]
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 10
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	position = Vector2(origin.x * mirrored, origin.y)
	scale = Vector2(mirrored, 1.0)
	if not _building.is_ghost:
		_elapsed += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 0.066:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.066)
		queue_redraw()

func _draw() -> void:
	if not _building:
		return
	# The isolated lower head moves less than a source pixel to remain attached.
	# It vibrates, rather than rotating as a physically modelled drill would.
	var vibration: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 0.48) * 0.55
	draw_texture(CUTTER, Vector2(400, 672 + vibration))
	if _building.is_ghost:
		return
	for i in range(LIGHTS.size()):
		var wave: float = sin(_elapsed * TAU / (6.6 + float(i)) + float(i) * 1.5)
		draw_rect(LIGHTS[i], Color(0.02, 0.12, 0.14, smoothstep(-0.35, 0.45, wave) * 0.7))
	# Soft molten pulse and a restrained moving highlight within the pool;
	# the glass ribs and metal frame are deliberately left untouched.
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * TAU / 5.5)
	draw_set_transform(Vector2(751, 294), 0.0, Vector2(1.8, 0.55))
	draw_circle(Vector2.ZERO, 30.0, Color(1.0, 0.76, 0.25, 0.025 + pulse * 0.05))
	var angle: float = fposmod(_elapsed * TAU / 7.0, TAU)
	draw_arc(Vector2.ZERO, 25.0, angle, angle + 0.65, 12, Color(1.0, 0.95, 0.60, 0.25), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Added gold moves along the existing feed belt; baked pieces remain fixed.
	for i in range(3):
		var t: float = fposmod(_elapsed / 4.3 + float(i) / 3.0, 1.0)
		var fade: float = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.82, 1.0, t))
		# The belt passes behind a foreground drive housing; hide ore there.
		var housing_occlusion: float = 1.0 - smoothstep(0.34, 0.40, t) + smoothstep(0.68, 0.74, t)
		fade *= clampf(housing_occlusion, 0.0, 1.0)
		var p := Vector2(510.0 + 131.0 * t, 454.0 - 80.0 * t)
		var ore := PackedVector2Array([p + Vector2(-3,-2), p + Vector2(1,-4), p + Vector2(4,-1), p + Vector2(3,2), p + Vector2(-2,2)])
		draw_colored_polygon(ore, Color(1.0, 0.73, 0.25, fade * 0.8))
	# Left input conveyor: small ore particles follow the visible straight
	# section and fade before the belt bends behind the machine.
	for i in range(2):
		var t: float = fposmod(_elapsed / 4.1 + float(i) * 0.5, 1.0)
		var fade: float = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.82, 1.0, t))
		var p := Vector2(90.0 + 65.0 * t, 430.0 - 41.0 * t)
		var ore := PackedVector2Array([p + Vector2(-3,-2), p + Vector2(1,-4), p + Vector2(4,-1), p + Vector2(3,2), p + Vector2(-2,2)])
		draw_colored_polygon(ore, Color(1.0, 0.73, 0.25, fade * 0.8))
	# Output conveyor carries a small ingot toward the storage section. The
	# ingots baked into the concept remain fixed; this is an added detail.
	for i in range(2):
		var t: float = fposmod(_elapsed / 5.3 + float(i) * 0.5, 1.0)
		var fade: float = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.82, 1.0, t))
		var p := Vector2(1125.0 + 80.0 * t, 346.0 + 49.0 * t)
		var ingot := PackedVector2Array([p + Vector2(-5,-2), p + Vector2(1,-5), p + Vector2(6,-2), p + Vector2(1,2)])
		draw_colored_polygon(ingot, Color(0.96, 0.67, 0.17, fade * 0.85))
		draw_line(p + Vector2(-3,-2), p + Vector2(1,-4), Color(1.0, 0.93, 0.55, fade * 0.75), 1.2, true)
	# Light exhaust rises from actual vents, not the glass dome.
	for i in range(VENTS.size()):
		var t: float = fposmod(_elapsed / 7.0 + float(i) * 0.25, 1.0)
		var p: Vector2 = VENTS[i] + Vector2(sin(t * 4.0 + float(i)) * 6.0, -38.0 * t)
		draw_circle(p, 2.5 + 7.5 * t, Color(0.68, 0.69, 0.67, sin(t * PI) * 0.12))
