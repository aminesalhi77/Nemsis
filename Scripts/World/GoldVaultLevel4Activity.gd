extends Node2D
## Visual only: shared gold pool is represented proportionally in each vault.
## Window crops and inpainting are approximate and require in-game inspection.
const FULL: Texture2D = preload("res://Assets/Buildings/GoldVaultSpace/GoldVault_Level_04_Full.png")
const PANES: Array[Rect2] = [Rect2(568, 415, 49, 57), Rect2(1074, 300, 58, 54)]
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 4 and not _building.is_ghost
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
	# Restrained, independent pulses stay inside existing cyan lamp faces.
	var dim: float = (0.5 + 0.5 * sin(_elapsed * TAU / 6.7)) * 0.55
	draw_colored_polygon(PackedVector2Array([Vector2(348, 255), Vector2(357, 250), Vector2(365, 257), Vector2(365, 298), Vector2(357, 305), Vector2(349, 299)]), Color(0.01, 0.12, 0.14, dim))
	var dim2: float = (0.5 + 0.5 * sin(_elapsed * TAU / 8.3 + 1.5)) * 0.5
	draw_circle(Vector2(394, 175), 6.0, Color(0.01, 0.12, 0.14, dim2))
	draw_circle(Vector2(671, 314), 6.0, Color(0.01, 0.12, 0.14, dim2))
	draw_circle(Vector2(949, 172), 6.0, Color(0.01, 0.12, 0.14, dim2))
	# Two tiny existing keypad LEDs flicker gently, without covering the panel.
	var blink: float = 0.25 + 0.35 * (0.5 + 0.5 * sin(_elapsed * TAU / 2.9))
	draw_circle(Vector2(590, 530), 2.2, Color(0.2, 1.0, 0.7, blink))
	draw_circle(Vector2(599, 548), 2.0, Color(1.0, 0.75, 0.25, blink))
