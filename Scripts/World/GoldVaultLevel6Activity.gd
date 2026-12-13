extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_06_Full.png")
const PANES: Array[Rect2] = [Rect2(454, 365, 27, 39), Rect2(509, 303, 36, 45), Rect2(582, 424, 41, 51)]
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 6 and not _building.is_ghost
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
	# Existing caged lamp breathes, with a brief double-dimming signal.
	var lamp_cycle: float = fposmod(_elapsed, 10.4)
	var blink: float = _soft_pulse(lamp_cycle, 7.2, 0.17) + _soft_pulse(lamp_cycle, 7.65, 0.17)
	var dim: float = clampf(0.27 + 0.16 * sin(_elapsed * TAU / 7.8) + 0.34 * blink, 0.0, 0.8)
	draw_colored_polygon(PackedVector2Array([Vector2(943, 233), Vector2(952, 227), Vector2(960, 234), Vector2(960, 277), Vector2(952, 283), Vector2(944, 277)]), Color(0.01, 0.12, 0.14, dim))
	# Consoles use separate timing; small scan marks stay inside the screens.
	var console_cycle: float = fposmod(_elapsed, 6.6)
	var left_led: float = 0.15 + 0.40 * _soft_pulse(console_cycle, 1.3, 0.45)
	var right_led: float = 0.15 + 0.40 * _soft_pulse(console_cycle, 4.4, 0.45)
	draw_circle(Vector2(678, 508), 1.8, Color(0.44, 1.0, 0.93, left_led))
	draw_circle(Vector2(985, 387), 1.6, Color(0.44, 1.0, 0.93, right_led))
	draw_line(Vector2(684, 501), Vector2(695, 498), Color(0.48, 1.0, 0.94, left_led * 0.6), 1.0, true)
	draw_line(Vector2(974, 381), Vector2(985, 378), Color(0.48, 1.0, 0.94, right_led * 0.6), 1.0, true)
	# Interpolate measured points on the upper cyan strip. This is a passing
	# highlight on stationary artwork, not rotation of the vault door.
	var path: Array[Vector2] = [Vector2(760, 417), Vector2(780, 382), Vector2(800, 360), Vector2(820, 342), Vector2(840, 327), Vector2(860, 318), Vector2(880, 311), Vector2(900, 307), Vector2(920, 309), Vector2(940, 319)]
	var travel: float = fposmod(_elapsed + 1.0, 9.0) / 3.0
	if travel < 1.0:
		var path_pos: float = travel * float(path.size() - 1)
		var index: int = mini(int(path_pos), path.size() - 2)
		var glint: Vector2 = path[index].lerp(path[index + 1], path_pos - float(index))
		var fade: float = sin(PI * travel) * 0.55
		draw_circle(glint, 2.6, Color(0.70, 1.0, 0.98, fade))
	# Coin glints occur only in the smallest positive fill region of each pane.
	if ratio > 0.0:
		var shine: float = fposmod(_elapsed, 8.7)
		draw_line(Vector2(464, 395), Vector2(469, 394), Color(1.0, 0.92, 0.65, _soft_pulse(shine, 1.4, 0.32) * 0.8), 1.5, true)
		draw_line(Vector2(527, 339), Vector2(532, 337), Color(1.0, 0.92, 0.65, _soft_pulse(shine, 4.0, 0.32) * 0.8), 1.5, true)
		draw_line(Vector2(598, 464), Vector2(604, 462), Color(1.0, 0.92, 0.65, _soft_pulse(shine, 6.8, 0.32) * 0.8), 1.5, true)

func _soft_pulse(time: float, center: float, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(time - center))
