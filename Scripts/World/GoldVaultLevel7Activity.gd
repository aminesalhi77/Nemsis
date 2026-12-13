extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_07_Full.png")
const PANES: Array[Rect2] = [Rect2(235, 320, 120, 230), Rect2(1118, 300, 120, 196)]
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 7 and not _building.is_ghost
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
	# At full capacity use the entire original, including the bottoms of both
	# cylinders; intermediate levels retain the approximate cropped reveal.
	if ratio >= 1.0:
		draw_texture(FULL, Vector2.ZERO)
	elif portion > 0.0:
		for pane: Rect2 in PANES:
			var height: float = pane.size.y * portion
			var part := Rect2(pane.position.x, pane.end.y - height, pane.size.x, height)
			draw_texture_rect_region(FULL, part, part)
	# Suggest individual stack tops at partial fill rather than leaving a bare
	# horizontal crop edge. These are approximate overlays, not isolated coins.
	if portion > 0.0 and portion < 1.0:
		for i in range(PANES.size()):
			var pane: Rect2 = PANES[i]
			var top: float = pane.end.y - pane.size.y * portion
			var centers: Array = [268.0, 300.0, 325.0] if i == 0 else [1147.0, 1171.0, 1197.0]
			for x in centers:
				var points := PackedVector2Array()
				for j in range(12):
					var a: float = float(j) * TAU / 12.0
					points.append(Vector2(float(x) + cos(a) * 7.0, top + sin(a) * 2.8))
				draw_colored_polygon(points, Color(0.79, 0.65, 0.29, 0.85))
				draw_line(Vector2(float(x) - 3.0, top), Vector2(float(x) + 3.0, top), Color(1.0, 0.87, 0.48, 0.65), 1.0)
	# Three security lamps pulse in a deliberate left-to-center-to-right
	# sequence. Their cages and housings stay part of the fixed artwork.
	var cycle: float = fposmod(_elapsed, 9.0)
	var left_dim: float = 0.15 + 0.42 * _soft_pulse(cycle, 1.4, 0.65)
	var middle_dim: float = 0.15 + 0.42 * _soft_pulse(cycle, 2.6, 0.65)
	var right_dim: float = 0.15 + 0.42 * _soft_pulse(cycle, 3.8, 0.65)
	draw_colored_polygon(PackedVector2Array([Vector2(331, 210), Vector2(355, 216), Vector2(355, 225), Vector2(332, 220)]), Color(0.01, 0.12, 0.14, left_dim))
	draw_colored_polygon(PackedVector2Array([Vector2(1116, 196), Vector2(1138, 191), Vector2(1140, 200), Vector2(1118, 205)]), Color(0.01, 0.12, 0.14, right_dim))
	draw_colored_polygon(PackedVector2Array([Vector2(862, 260), Vector2(891, 253), Vector2(894, 269), Vector2(864, 277)]), Color(0.01, 0.12, 0.14, middle_dim))
	# Two keypad indicators update independently without shifting the panel.
	var keypad_cycle: float = fposmod(_elapsed, 5.6)
	var led1: float = 0.16 + 0.43 * _soft_pulse(keypad_cycle, 1.1, 0.4)
	var led2: float = 0.16 + 0.43 * _soft_pulse(keypad_cycle, 3.5, 0.4)
	draw_circle(Vector2(1027, 410), 1.8, Color(0.5, 1.0, 0.95, led1))
	draw_circle(Vector2(1033, 426), 1.5, Color(0.5, 1.0, 0.95, led2))
	# Passing reflection on the fixed metal rim; no fake door rotation.
	var sweep: float = fposmod(_elapsed + 1.6, 10.3) / 3.0
	if sweep < 1.0:
		var start := Vector2(785, 379)
		var control := Vector2(845, 282)
		var end := Vector2(947, 322)
		var glint: Vector2 = start.lerp(control, sweep).lerp(control.lerp(end, sweep), sweep)
		var strength: float = sin(sweep * PI) * 0.6
		draw_circle(glint, 2.8, Color(1.0, 0.92, 0.70, strength))
		draw_line(glint + Vector2(-3, 3), glint + Vector2(3, -3), Color(1.0, 0.96, 0.79, strength * 0.8), 1.3, true)
	# Short highlights in the lower glass, only when coins are present. These
	# stay between the vertical bars and below the horizontal crossbars.
	if ratio > 0.0:
		var shine: float = fposmod(_elapsed, 7.8)
		var left: float = _soft_pulse(shine, 1.9, 0.34)
		var right: float = _soft_pulse(shine, 5.2, 0.34)
		draw_line(Vector2(267, 520), Vector2(273, 518), Color(1.0, 0.92, 0.65, left * 0.8), 1.5, true)
		draw_line(Vector2(1163, 465), Vector2(1169, 463), Color(1.0, 0.92, 0.65, right * 0.8), 1.5, true)

func _soft_pulse(time: float, center: float, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(time - center))
