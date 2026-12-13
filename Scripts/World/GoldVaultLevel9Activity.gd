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
	if _redraw_elapsed >= 0.1:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.1)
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
	# The central beacon and rooftop indicators have independent slow pulses.
	var beacon: float = (0.5 + 0.5 * sin(_elapsed * TAU / 6.4)) * 0.48
	var status: float = (0.5 + 0.5 * sin(_elapsed * TAU / 8.1 + 1.0)) * 0.42
	draw_colored_polygon(PackedVector2Array([Vector2(481, 246), Vector2(494, 240), Vector2(507, 247), Vector2(507, 286), Vector2(494, 292), Vector2(482, 286)]), Color(0.01, 0.12, 0.14, beacon))
	draw_colored_polygon(PackedVector2Array([Vector2(650, 111), Vector2(675, 113), Vector2(674, 120), Vector2(650, 119)]), Color(0.01, 0.12, 0.14, status))
	draw_colored_polygon(PackedVector2Array([Vector2(770, 107), Vector2(789, 103), Vector2(791, 111), Vector2(772, 114)]), Color(0.01, 0.12, 0.14, status))
	# Dim a short existing edge strip; no movement of the structure itself.
	draw_colored_polygon(PackedVector2Array([Vector2(693, 400), Vector2(843, 433), Vector2(840, 438), Vector2(692, 405)]), Color(0.01, 0.12, 0.14, status))
