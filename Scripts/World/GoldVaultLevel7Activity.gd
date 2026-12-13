extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_07_Full.png")
const PANES: Array[Rect2] = [Rect2(235, 320, 120, 230), Rect2(1118, 300, 120, 180)]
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
	if _redraw_elapsed >= 0.1:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.1)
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
	if portion > 0.0:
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
	# Independent dimming of the three existing cyan lamps.
	var a: float = (0.5 + 0.5 * sin(_elapsed * TAU / 7.4)) * 0.45
	var b: float = (0.5 + 0.5 * sin(_elapsed * TAU / 9.1 + 1.0)) * 0.45
	draw_colored_polygon(PackedVector2Array([Vector2(331, 210), Vector2(355, 216), Vector2(355, 225), Vector2(332, 220)]), Color(0.01, 0.12, 0.14, a))
	draw_colored_polygon(PackedVector2Array([Vector2(1116, 196), Vector2(1138, 191), Vector2(1140, 200), Vector2(1118, 205)]), Color(0.01, 0.12, 0.14, b))
	draw_colored_polygon(PackedVector2Array([Vector2(862, 260), Vector2(891, 253), Vector2(894, 269), Vector2(864, 277)]), Color(0.01, 0.12, 0.14, a))
	var led: float = 0.18 + 0.4 * (0.5 + 0.5 * sin(_elapsed * TAU / 3.2))
	draw_circle(Vector2(1027, 410), 2.0, Color(0.5, 1.0, 0.95, led))
