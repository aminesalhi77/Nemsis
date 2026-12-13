extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_09_Full.png")
const COINS: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_09_Coins.png")
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 9 and not _building.is_ghost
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
	# Stock whole bays in stages; this avoids slicing piles and their bars.
	if ratio >= 1.0:
		draw_texture(FULL, Vector2.ZERO)
	elif ratio > 0.0:
		var regions: Array[Rect2] = [Rect2(125, 350, 142, 118)]
		if ratio >= 0.66:
			regions = [Rect2(125, 350, 142, 118), Rect2(330, 190, 96, 63), Rect2(798, 280, 124, 93), Rect2(940, 250, 81, 104), Rect2(1055, 235, 66, 83), Rect2(750, 451, 306, 154), Rect2(1098, 385, 103, 164)]
		elif ratio >= 0.33:
			regions = [Rect2(125, 350, 142, 118), Rect2(750, 451, 306, 154)]
		for region: Rect2 in regions:
			draw_texture_rect_region(COINS, region, region)
	# Central beacon breathes and briefly double-blinks; the two rooftop
	# indicators respond in sequence. Their housings stay fixed.
	var cycle: float = fposmod(_elapsed, 10.8)
	var blink: float = _soft_pulse(cycle, 7.4, 0.18) + _soft_pulse(cycle, 7.85, 0.18)
	var beacon: float = clampf(0.24 + 0.16 * sin(_elapsed * TAU / 6.4) + blink * 0.34, 0.0, 0.8)
	var status_a: float = 0.12 + 0.40 * _soft_pulse(cycle, 1.5, 0.7)
	var status_b: float = 0.12 + 0.40 * _soft_pulse(cycle, 3.0, 0.7)
	draw_colored_polygon(PackedVector2Array([Vector2(481, 246), Vector2(494, 240), Vector2(507, 247), Vector2(507, 286), Vector2(494, 292), Vector2(482, 286)]), Color(0.01, 0.12, 0.14, beacon))
	draw_colored_polygon(PackedVector2Array([Vector2(650, 111), Vector2(675, 113), Vector2(674, 120), Vector2(650, 119)]), Color(0.01, 0.12, 0.14, status_a))
	draw_colored_polygon(PackedVector2Array([Vector2(770, 107), Vector2(789, 103), Vector2(791, 111), Vector2(772, 114)]), Color(0.01, 0.12, 0.14, status_b))
	draw_colored_polygon(PackedVector2Array([Vector2(693, 400), Vector2(843, 433), Vector2(840, 438), Vector2(692, 405)]), Color(0.01, 0.12, 0.14, status_b * 0.75))
	# Passing security highlight follows measured points on the upper cyan
	# ring. The ring and door are static, not rotating or detached.
	var path: Array[Vector2] = [Vector2(355, 465), Vector2(375, 415), Vector2(395, 389), Vector2(415, 375), Vector2(435, 369), Vector2(455, 368), Vector2(475, 372), Vector2(495, 380), Vector2(515, 393), Vector2(535, 412), Vector2(555, 448)]
	var travel: float = fposmod(_elapsed + 1.2, 9.8) / 3.3
	if travel < 1.0:
		var path_pos: float = travel * float(path.size() - 1)
		var index: int = mini(int(path_pos), path.size() - 2)
		var glint: Vector2 = path[index].lerp(path[index + 1], path_pos - float(index))
		var fade: float = sin(PI * travel) * 0.55
		draw_circle(glint, 2.7, Color(0.70, 1.0, 0.98, fade))
	# Left window is stocked at any positive balance; the larger front bay
	# only becomes stocked at one third. Keep reflections inside those gates.
	if ratio > 0.0:
		var shine: float = fposmod(_elapsed, 8.4)
		var left: float = _soft_pulse(shine, 1.7, 0.35)
		draw_line(Vector2(176, 433), Vector2(182, 431), Color(1.0, 0.92, 0.65, left * 0.8), 1.5, true)
		if ratio >= 0.33:
			var front: float = _soft_pulse(shine, 5.3, 0.35)
			draw_line(Vector2(850, 560), Vector2(856, 558), Color(1.0, 0.92, 0.65, front * 0.8), 1.5, true)

func _soft_pulse(time: float, center: float, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(time - center))
