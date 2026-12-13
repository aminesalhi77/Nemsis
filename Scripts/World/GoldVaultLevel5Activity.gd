extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_05_Full.png")
const PANES: Array[Rect2] = [Rect2(345, 340, 70, 154), Rect2(568, 446, 85, 146)]
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 5 and not _building.is_ghost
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
	# Gentle dimming stays inside three existing cyan roof-edge lamps.
	var phase: float = _elapsed * TAU / 7.2
	var dim_a: float = (0.5 + 0.5 * sin(phase)) * 0.4
	var dim_b: float = (0.5 + 0.5 * sin(phase + 1.4)) * 0.4
	draw_colored_polygon(PackedVector2Array([Vector2(394, 214), Vector2(441, 237), Vector2(438, 245), Vector2(392, 222)]), Color(0.01, 0.12, 0.14, dim_a))
	draw_colored_polygon(PackedVector2Array([Vector2(534, 285), Vector2(581, 306), Vector2(578, 313), Vector2(531, 293)]), Color(0.01, 0.12, 0.14, dim_b))
	draw_colored_polygon(PackedVector2Array([Vector2(740, 304), Vector2(783, 284), Vector2(787, 292), Vector2(744, 312)]), Color(0.01, 0.12, 0.14, dim_a))
