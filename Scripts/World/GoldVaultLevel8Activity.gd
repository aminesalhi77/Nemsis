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
	if _redraw_elapsed >= 0.05:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.05)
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
	# The center strip breathes while the two caged lamps run independent
	# slow pulses. The metal cages and dome remain part of the fixed artwork.
	var cycle: float = fposmod(_elapsed, 10.8)
	var dim: float = 0.17 + 0.23 * (0.5 + 0.5 * sin(_elapsed * TAU / 8.5))
	var front: float = clampf(0.24 + 0.16 * sin(_elapsed * TAU / 6.7) + 0.30 * _soft_pulse(cycle, 7.2, 0.18), 0.0, 0.8)
	var side: float = clampf(0.24 + 0.16 * sin(_elapsed * TAU / 7.9 + 1.3) + 0.30 * _soft_pulse(cycle, 8.3, 0.18), 0.0, 0.8)
	draw_colored_polygon(PackedVector2Array([Vector2(591, 346), Vector2(808, 346), Vector2(808, 356), Vector2(591, 356)]), Color(0.01, 0.12, 0.14, dim))
	draw_colored_polygon(PackedVector2Array([Vector2(804, 531), Vector2(814, 526), Vector2(822, 533), Vector2(822, 565), Vector2(814, 571), Vector2(805, 565)]), Color(0.01, 0.12, 0.14, front))
	draw_colored_polygon(PackedVector2Array([Vector2(1108, 424), Vector2(1116, 419), Vector2(1123, 426), Vector2(1123, 458), Vector2(1116, 463), Vector2(1109, 457)]), Color(0.01, 0.12, 0.14, side))
	# A brief glint travels within the horizontal cyan strip and fades out.
	# No dome ribs, shelves or vault-door pieces are moved.
	var travel: float = fposmod(_elapsed + 1.4, 9.4) / 3.0
	if travel < 1.0:
		var x: float = lerpf(601.0, 798.0, travel)
		var strength: float = sin(PI * travel) * 0.55
		draw_line(Vector2(x - 4.0, 351), Vector2(x + 4.0, 351), Color(0.72, 1.0, 0.98, strength), 2.0, true)
	# The chosen central shelf and front porthole contain visible coin art in
	# every positive fill stage. No gold glints appear for an empty pool.
	if ratio > 0.0:
		var shine: float = fposmod(_elapsed, 8.1)
		var shelf: float = _soft_pulse(shine, 2.1, 0.34)
		var window: float = _soft_pulse(shine, 5.5, 0.34)
		draw_line(Vector2(698, 250), Vector2(704, 248), Color(1.0, 0.92, 0.65, shelf * 0.8), 1.6, true)
		draw_line(Vector2(590, 555), Vector2(596, 553), Color(1.0, 0.92, 0.65, window * 0.8), 1.6, true)

func _soft_pulse(time: float, center: float, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(time - center))
