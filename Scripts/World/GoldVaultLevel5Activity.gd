extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_05_Full.png")
const PANES: Array[Rect2] = [Rect2(345, 340, 70, 154), Rect2(568, 446, 85, 146)]
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 5 and not _building.is_ghost
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	position = Vector2(origin.x * mirrored, origin.y)
	scale = Vector2(mirrored, 1.0)
	_elapsed += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 0.05:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.05)
		queue_redraw()

func _draw() -> void:
	if not GameManager or not _building or _building.is_ghost:
		return
	var ratio: float = clampf(float(GameManager.current_gold) / float(maxi(GameManager.max_gold_capacity, 1)), 0.0, 1.0)
	# Zero is empty. Increasing shared balance reveals more of the original coins.
	var portion: float = 0.0
	if ratio >= 1.0:
		portion = 1.0
	elif ratio >= 0.66:
		portion = 0.8
	elif ratio >= 0.33:
		portion = 0.6
	elif ratio > 0.0:
		portion = 0.35
	# At capacity restore the complete original full artwork; partial stages
	# continue to use the approximate cropped window reveal.
	if ratio >= 1.0:
		draw_texture(FULL, Vector2.ZERO)
	elif portion > 0.0:
		for pane: Rect2 in PANES:
			var height: float = pane.size.y * portion
			var part := Rect2(pane.position.x, pane.end.y - height, pane.size.x, height)
			draw_texture_rect_region(FULL, part, part)
	# Existing edge panels dim in a staggered sequence. Their housings remain
	# fixed; the polygons stay within the authored cyan faces.
	var cycle: float = fposmod(_elapsed, 8.4)
	var dim_a: float = 0.14 + 0.38 * _soft_pulse(cycle, 1.4, 0.8)
	var dim_b: float = 0.14 + 0.38 * _soft_pulse(cycle, 2.6, 0.8)
	var dim_c: float = 0.14 + 0.38 * _soft_pulse(cycle, 3.8, 0.8)
	draw_colored_polygon(PackedVector2Array([Vector2(394, 214), Vector2(441, 237), Vector2(438, 245), Vector2(392, 222)]), Color(0.01, 0.12, 0.14, dim_a))
	draw_colored_polygon(PackedVector2Array([Vector2(534, 285), Vector2(581, 306), Vector2(578, 313), Vector2(531, 293)]), Color(0.01, 0.12, 0.14, dim_b))
	draw_colored_polygon(PackedVector2Array([Vector2(740, 304), Vector2(783, 284), Vector2(787, 292), Vector2(744, 312)]), Color(0.01, 0.12, 0.14, dim_c))
	# A short scan runs along the existing illuminated roof slats. This is a
	# light overlay, not a moving vent or separate floating geometry.
	var roof_time: float = fposmod(_elapsed, 7.4)
	var slat_starts: Array[Vector2] = [Vector2(590, 78), Vector2(606, 87), Vector2(622, 96), Vector2(638, 105), Vector2(654, 112)]
	var slat_ends: Array[Vector2] = [Vector2(659, 47), Vector2(675, 53), Vector2(691, 62), Vector2(707, 70), Vector2(718, 80)]
	for i in range(slat_starts.size()):
		var pulse: float = _soft_pulse(roof_time, 0.9 + 0.35 * float(i), 0.38)
		draw_line(slat_starts[i], slat_ends[i], Color(0.48, 1.0, 0.96, pulse * 0.32), 1.5, true)
	# Subtle glint on the fixed door rim; baked gears remain completely still.
	var sweep: float = fposmod(_elapsed + 2.1, 10.0) / 2.9
	if sweep < 1.0:
		var start := Vector2(803, 370)
		var control := Vector2(858, 282)
		var end := Vector2(942, 311)
		var glint: Vector2 = start.lerp(control, sweep).lerp(control.lerp(end, sweep), sweep)
		var strength: float = sin(sweep * PI) * 0.6
		draw_circle(glint, 2.7, Color(1.0, 0.92, 0.70, strength))
		draw_line(glint + Vector2(-3, 3), glint + Vector2(3, -3), Color(1.0, 0.96, 0.79, strength * 0.8), 1.3, true)
	# Keep glints within the lower part of each bay that exists even at low
	# fill. No gold-like glints are drawn when the shared pool is empty.
	if ratio > 0.0:
		var shine: float = fposmod(_elapsed, 8.0)
		var left: float = _soft_pulse(shine, 2.0, 0.35)
		var right: float = _soft_pulse(shine, 5.4, 0.35)
		draw_line(Vector2(382, 461), Vector2(388, 459), Color(1.0, 0.92, 0.65, left * 0.8), 1.6, true)
		draw_line(Vector2(594, 558), Vector2(600, 556), Color(1.0, 0.92, 0.65, right * 0.8), 1.6, true)

func _soft_pulse(time: float, center: float, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(time - center))
