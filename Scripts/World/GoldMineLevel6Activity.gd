extends Node2D
## Level 6 smelter screens, exhaust and twin drills; source-image pixels.
const LEFT_DRILL: Texture2D = preload("res://Assets/Buildings/GoldMineSpace/Effects/Level06_DrillLeft.png")
const RIGHT_DRILL: Texture2D = preload("res://Assets/Buildings/GoldMineSpace/Effects/Level06_DrillRight.png")
const SCREENS: Array[Rect2] = [
	Rect2(535, 216, 24, 20), Rect2(479, 375, 30, 26),
	Rect2(877, 299, 28, 20), Rect2(520, 520, 32, 21), Rect2(730, 291, 17, 20),
]
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	# Detached pieces are still drawn in their rest positions on ghosts.
	visible = _building.current_level == 6
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	position = Vector2(origin.x * mirrored, origin.y)
	scale = Vector2(mirrored, 1.0)
	if not _building.is_ghost:
		_elapsed += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 0.066:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.066)
		queue_redraw()

func _draw() -> void:
	if not _building:
		return
	# Tiny reciprocal movements along each drill's axis; not axial spin.
	var left_motion: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 1.8)
	var right_motion: float = 0.0 if _building.is_ghost else sin(_elapsed * TAU / 2.1 + 1.6)
	draw_texture(LEFT_DRILL, Vector2(139, 406) + Vector2(-0.65, 1.1) * left_motion)
	draw_texture(RIGHT_DRILL, Vector2(1162, 414) + Vector2(0.65, 1.1) * right_motion)
	if _building.is_ghost:
		return
	# Modest warm pulse over the glass, with original molten detail visible.
	var heat: float = 0.5 + 0.5 * sin(_elapsed * TAU / 4.3)
	draw_set_transform(Vector2(624, 431), 0.0, Vector2(1.25, 0.72))
	draw_circle(Vector2.ZERO, 33.0, Color(1.0, 0.68, 0.16, 0.035 + 0.055 * heat))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in range(SCREENS.size()):
		var wave: float = sin(_elapsed * TAU / (6.5 + float(i) * 0.8) + float(i) * 1.4)
		draw_rect(SCREENS[i], Color(0.015, 0.11, 0.12, smoothstep(-0.35, 0.5, wave) * 0.55))
	# Animated smoke replaces the pink smoke painted into the original sky.
	for i in range(4):
		var t: float = fposmod(_elapsed / 6.0 + float(i) / 4.0, 1.0)
		var mouth := Vector2(735, 73) if i % 2 == 0 else Vector2(788, 44)
		var p := mouth + Vector2(sin(t * 4.0 + float(i)) * 8.0, -60.0 * t)
		draw_circle(p, 3.0 + 10.0 * t, Color(0.68, 0.69, 0.67, sin(t * PI) * 0.16))
