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
	if _redraw_elapsed >= 0.05:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.05)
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
	# At capacity restore the complete original full artwork; partial stages
	# continue to use the approximate cropped window reveal.
	if ratio >= 1.0:
		draw_texture(FULL, Vector2.ZERO)
	elif portion > 0.0:
		for pane: Rect2 in PANES:
			var height: float = pane.size.y * portion
			var part := Rect2(pane.position.x, pane.end.y - height, pane.size.x, height)
			draw_texture_rect_region(FULL, part, part)
	# Alternating security cycle: each lamp breathes, then briefly dims in turn.
	# Only the existing glass interiors are overlaid; both cages stay static.
	var cycle: float = fposmod(_elapsed, 10.0)
	var wave: float = sin(_elapsed * TAU / 7.8)
	var right_dim: float = clampf(0.28 + 0.16 * wave + 0.32 * _soft_pulse(cycle, 3.0, 0.19), 0.0, 0.8)
	var left_dim: float = clampf(0.28 - 0.16 * wave + 0.32 * _soft_pulse(cycle, 8.0, 0.19), 0.0, 0.8)
	draw_colored_polygon(PackedVector2Array([Vector2(994, 247), Vector2(1003, 243), Vector2(1012, 250), Vector2(1012, 294), Vector2(1004, 300), Vector2(995, 294)]), Color(0.01, 0.12, 0.14, right_dim))
	draw_colored_polygon(PackedVector2Array([Vector2(362, 262), Vector2(371, 256), Vector2(380, 264), Vector2(380, 307), Vector2(372, 314), Vector2(363, 307)]), Color(0.01, 0.12, 0.14, left_dim))
	# A slow highlight travels over the existing upper door rim and fades out.
	# This is a reflection, not a fake rotating wheel or a detached component.
	var sweep: float = fposmod(_elapsed + 1.0, 10.2) / 3.0
	if sweep < 1.0:
		var start := Vector2(807, 361)
		var control := Vector2(868, 276)
		var end := Vector2(944, 313)
		var glint: Vector2 = start.lerp(control, sweep).lerp(control.lerp(end, sweep), sweep)
		var strength: float = sin(sweep * PI) * 0.62
		draw_circle(glint, 2.8, Color(1.0, 0.92, 0.70, strength))
		draw_line(glint + Vector2(-4, 3), glint + Vector2(4, -3), Color(1.0, 0.96, 0.79, strength * 0.8), 1.3, true)
	# Staggered coin reflections occur only when the shared pool is nonempty.
	# Coordinates sit in the smallest positive reveal of the two portholes.
	if ratio > 0.0:
		var shine: float = fposmod(_elapsed, 7.6)
		var first: float = _soft_pulse(shine, 1.7, 0.35)
		var second: float = _soft_pulse(shine, 5.1, 0.35)
		draw_line(Vector2(590, 458), Vector2(596, 456), Color(1.0, 0.92, 0.65, first * 0.8), 1.6, true)
		draw_line(Vector2(718, 433), Vector2(725, 431), Color(1.0, 0.92, 0.65, second * 0.8), 1.6, true)

func _soft_pulse(time: float, center: float, radius: float) -> float:
	return 1.0 - smoothstep(0.0, radius, absf(time - center))
