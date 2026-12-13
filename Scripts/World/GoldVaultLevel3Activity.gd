extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_03_Full.png")
const PANES: Array[Rect2] = [Rect2(568, 415, 49, 57), Rect2(704, 398, 38, 45)]
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 3 and not _building.is_ghost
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
	# Dim just the interior of the existing cyan lamp; leave the cage in place.
	var dim: float = (0.5 + 0.5 * sin(_elapsed * TAU / 6.3)) * 0.55
	draw_colored_polygon(PackedVector2Array([Vector2(994, 247), Vector2(1003, 243), Vector2(1012, 250), Vector2(1012, 294), Vector2(1004, 300), Vector2(995, 294)]), Color(0.01, 0.12, 0.14, dim))

	# Left caged lamp uses a separate, slower cycle; the cage remains static.
	var left_dim: float = (0.5 + 0.5 * sin(_elapsed * TAU / 8.1 + 1.2)) * 0.55
	draw_colored_polygon(PackedVector2Array([Vector2(362, 262), Vector2(371, 256), Vector2(380, 264), Vector2(380, 307), Vector2(372, 314), Vector2(363, 307)]), Color(0.01, 0.12, 0.14, left_dim))
