extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_04_Full.png")
const PANES: Array[Rect2] = [Rect2(568, 415, 49, 57), Rect2(1074, 300, 58, 54)]
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 4 and not _building.is_ghost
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
	# Caged lamp breathes with occasional double-dimming security blinks.
	var cycle: float = fposmod(_elapsed, 10.6)
	var blinks: float = _soft_pulse(cycle, 7.6, 0.18) + _soft_pulse(cycle, 8.05, 0.18)
	var dim: float = clampf(0.27 + 0.17 * sin(_elapsed * TAU / 6.7) + blinks * 0.35, 0.0, 0.8)
	draw_colored_polygon(PackedVector2Array([Vector2(348, 255), Vector2(357, 250), Vector2(365, 257), Vector2(365, 298), Vector2(357, 305), Vector2(349, 299)]), Color(0.01, 0.12, 0.14, dim))
	# Existing three rooftop indicators dim sequentially, not in lockstep.
	var roof_cycle: float = fposmod(_elapsed, 8.4)
	var roof_points: Array[Vector2] = [Vector2(394, 175), Vector2(671, 314), Vector2(949, 172)]
	for i in range(roof_points.size()):
		var pulse: float = _soft_pulse(roof_cycle, 1.5 + float(i) * 1.2, 0.65)
		draw_circle(roof_points[i], 5.5, Color(0.01, 0.12, 0.14, 0.12 + pulse * 0.40))
	# Small asynchronous status activity on the original keypad.
	var led_time: float = fposmod(_elapsed, 5.2)
	var green: float = 0.18 + 0.5 * _soft_pulse(led_time, 1.2, 0.4)
	var amber: float = 0.16 + 0.5 * _soft_pulse(led_time, 3.7, 0.35)
	draw_circle(Vector2(590, 530), 2.2, Color(0.2, 1.0, 0.7, green))
	draw_circle(Vector2(599, 548), 2.0, Color(1.0, 0.75, 0.25, amber))
	# Optical highlight on the fixed door's upper metal rim.
	var sweep: float = fposmod(_elapsed + 1.3, 9.0) / 2.7
	if sweep < 1.0:
		var start := Vector2(376, 366)
		var control := Vector2(405, 286)
		var end := Vector2(476, 316)
		var glint: Vector2 = start.lerp(control, sweep).lerp(control.lerp(end, sweep), sweep)
		var strength: float = sin(sweep * PI) * 0.6
		draw_circle(glint, 2.8, Color(1.0, 0.92, 0.70, strength))
		draw_line(glint + Vector2(-3, 3), glint + Vector2(3, -3), Color(1.0, 0.96, 0.79, strength * 0.8), 1.3, true)
	# The rear window's bars remain untouched. A glint stays in the visible
	# lower portion of the round pane only when gold is present.
	if ratio > 0.0:
		var shine: float = _soft_pulse(fposmod(_elapsed, 7.4), 2.7, 0.38)
		draw_line(Vector2(590, 458), Vector2(596, 456), Color(1.0, 0.92, 0.65, shine * 0.8), 1.6, true)

func _soft_pulse(time: float, center: float, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(time - center))
