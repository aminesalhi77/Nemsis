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
	if _redraw_elapsed >= 0.1:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.1)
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
	# Tower panels and the front lamp breathe independently; walkways stay still.
	var tower: float = (0.5 + 0.5 * sin(_elapsed * TAU / 7.9)) * 0.4
	var front: float = (0.5 + 0.5 * sin(_elapsed * TAU / 6.3 + 1.1)) * 0.46
	draw_colored_polygon(PackedVector2Array([Vector2(640, 177), Vector2(650, 180), Vector2(648, 191), Vector2(638, 188)]), Color(0.01, 0.12, 0.14, tower))
	draw_colored_polygon(PackedVector2Array([Vector2(738, 178), Vector2(746, 176), Vector2(752, 188), Vector2(743, 192)]), Color(0.01, 0.12, 0.14, tower))
	draw_colored_polygon(PackedVector2Array([Vector2(765, 608), Vector2(770, 605), Vector2(774, 609), Vector2(774, 623), Vector2(770, 627), Vector2(765, 623)]), Color(0.01, 0.12, 0.14, front))
	var led: float = 0.18 + 0.35 * (0.5 + 0.5 * sin(_elapsed * TAU / 3.3))
	draw_circle(Vector2(690, 457), 1.5, Color(0.5, 1.0, 0.92, led))
