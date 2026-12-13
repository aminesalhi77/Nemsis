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
	# The caged light breathes slowly; the metal cage remains baked in place.
	var dim: float = (0.5 + 0.5 * sin(_elapsed * TAU / 7.8)) * 0.5
	draw_colored_polygon(PackedVector2Array([Vector2(943, 233), Vector2(952, 227), Vector2(960, 234), Vector2(960, 277), Vector2(952, 283), Vector2(944, 277)]), Color(0.01, 0.12, 0.14, dim))
	# Minute console pixels suggest status updates without moving the screens.
	var scan: float = 0.2 + 0.38 * (0.5 + 0.5 * sin(_elapsed * TAU / 3.7))
	draw_circle(Vector2(678, 508), 2.0, Color(0.44, 1.0, 0.93, scan))
	draw_circle(Vector2(985, 387), 1.8, Color(0.44, 1.0, 0.93, scan))
	# Faint travelling glint along the already luminous door rim.
	var t: float = fposmod(_elapsed / 5.5, 1.0)
	var glint: Vector2 = Vector2(765.0 + 91.0 * t, 415.0 - 105.0 * t + 42.0 * t * t)
	var fade: float = sin(PI * t) * 0.38
	draw_circle(glint, 2.4, Color(0.65, 1.0, 0.98, fade))
