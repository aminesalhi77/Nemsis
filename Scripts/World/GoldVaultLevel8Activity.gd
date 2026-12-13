extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_08_Full.png")
const COINS: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_08_Coins.png")
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 8 and not _building.is_ghost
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
	# Stock separate shelf groups rather than cutting the dome into horizontal
	# bands. At full capacity restore the complete original full artwork.
	if ratio >= 1.0:
		draw_texture(FULL, Vector2.ZERO)
	elif ratio > 0.0:
		var regions: Array[Rect2] = [Rect2(675, 85, 54, 217), Rect2(574, 535, 37, 33)]
		if ratio >= 0.66:
			regions = [Rect2(465, 85, 476, 217), Rect2(574, 535, 37, 33)]
		elif ratio >= 0.33:
			regions = [Rect2(530, 185, 345, 117), Rect2(574, 535, 37, 33)]
		for region: Rect2 in regions:
			draw_texture_rect_region(COINS, region, region)
	# The long center strip and the two side lamps breathe at different rates.
	var dim: float = (0.5 + 0.5 * sin(_elapsed * TAU / 8.5)) * 0.45
	var side: float = (0.5 + 0.5 * sin(_elapsed * TAU / 6.7 + 1.3)) * 0.45
	draw_colored_polygon(PackedVector2Array([Vector2(591, 346), Vector2(808, 346), Vector2(808, 356), Vector2(591, 356)]), Color(0.01, 0.12, 0.14, dim))
	draw_colored_polygon(PackedVector2Array([Vector2(804, 531), Vector2(814, 526), Vector2(822, 533), Vector2(822, 565), Vector2(814, 571), Vector2(805, 565)]), Color(0.01, 0.12, 0.14, side))
	draw_colored_polygon(PackedVector2Array([Vector2(1108, 424), Vector2(1116, 419), Vector2(1123, 426), Vector2(1123, 458), Vector2(1116, 463), Vector2(1109, 457)]), Color(0.01, 0.12, 0.14, side))
