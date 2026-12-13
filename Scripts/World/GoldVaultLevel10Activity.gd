extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_10_Full.png")
const COINS: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_10_Coins.png")
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 10 and not _building.is_ghost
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
	# Distribute stock between tower and front windows; the complete source
	# artwork appears at capacity. Coin isolation is an approximate color mask.
	if ratio >= 1.0:
		draw_texture(FULL, Vector2.ZERO)
	elif ratio > 0.0:
		var regions: Array[Rect2] = [Rect2(813, 604, 66, 54)]
		if ratio >= 0.66:
			regions = [Rect2(0, 0, 1376, 768)]
		elif ratio >= 0.33:
			regions = [Rect2(813, 604, 66, 54), Rect2(922, 440, 34, 94), Rect2(678, 315, 30, 116), Rect2(790, 428, 40, 47)]
		for region: Rect2 in regions:
			draw_texture_rect_region(COINS, region, region)
	# Tower panels dim in sequence; the front lamp breathes and double-blinks.
	# All hardware, antennas and glass-panel frames stay in the fixed artwork.
	var cycle: float = fposmod(_elapsed, 10.8)
	var tower_a: float = 0.13 + 0.37 * _soft_pulse(cycle, 1.4, 0.7)
	var tower_b: float = 0.13 + 0.37 * _soft_pulse(cycle, 2.7, 0.7)
	var blink: float = _soft_pulse(cycle, 7.4, 0.17) + _soft_pulse(cycle, 7.85, 0.17)
	var front: float = clampf(0.25 + 0.16 * sin(_elapsed * TAU / 6.3) + blink * 0.32, 0.0, 0.8)
	draw_colored_polygon(PackedVector2Array([Vector2(640, 177), Vector2(650, 180), Vector2(648, 191), Vector2(638, 188)]), Color(0.01, 0.12, 0.14, tower_a))
	draw_colored_polygon(PackedVector2Array([Vector2(738, 178), Vector2(746, 176), Vector2(752, 188), Vector2(743, 192)]), Color(0.01, 0.12, 0.14, tower_b))
	draw_colored_polygon(PackedVector2Array([Vector2(765, 608), Vector2(770, 605), Vector2(774, 609), Vector2(774, 623), Vector2(770, 627), Vector2(765, 623)]), Color(0.01, 0.12, 0.14, front))
	# A quiet console indicator blinks independently from the tower lights.
	var led: float = 0.14 + 0.38 * _soft_pulse(fposmod(_elapsed, 5.8), 2.1, 0.4)
	draw_circle(Vector2(690, 457), 1.5, Color(0.5, 1.0, 0.92, led))
	# Passing reflection stays within the central glass panel, between frames.
	var travel: float = fposmod(_elapsed + 1.3, 9.6) / 2.8
	if travel < 1.0:
		var x: float = lerpf(660.0, 710.0, travel)
		var strength: float = sin(PI * travel) * 0.42
		draw_line(Vector2(x - 2.0, 526), Vector2(x + 2.0, 524), Color(0.75, 1.0, 0.97, strength), 1.8, true)
	# The front bay is visible at any positive balance. The central tower bay
	# is stocked only from the one-third fill stage onward.
	if ratio > 0.0:
		var shine: float = fposmod(_elapsed, 8.6)
		var front_coin: float = _soft_pulse(shine, 1.9, 0.34)
		draw_line(Vector2(835, 643), Vector2(840, 641), Color(1.0, 0.92, 0.65, front_coin * 0.8), 1.5, true)
		if ratio >= 0.33:
			var tower_coin: float = _soft_pulse(shine, 5.5, 0.34)
			draw_line(Vector2(693, 406), Vector2(698, 404), Color(1.0, 0.92, 0.65, tower_coin * 0.8), 1.5, true)

func _soft_pulse(time: float, center: float, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(time - center))
