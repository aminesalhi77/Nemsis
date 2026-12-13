extends Node2D
## Ambient, rigid-sprite lean, not a separately animated hand/typing rig.
## Positions and depth are approximations and require in-game visual review.
const SCIENTIST: Texture2D = preload("res://Assets/Buildings/Breeder/Breeder_Scientist.png")
const POSITIONS := {1: [Vector2(638, 583)], 2: [Vector2(636, 612)], 3: [Vector2(640, 607), Vector2(770, 607)]}
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = not _building.is_ghost and POSITIONS.has(_building.current_level)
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
	if not _building or _building.is_ghost or not POSITIONS.has(_building.current_level):
		return
	var stations: Array = POSITIONS[_building.current_level]
	for i in range(stations.size()):
		# Tiny, slow movement around the feet keeps the one-piece body joined.
		# It suggests attention at the console; no finger typing is claimed.
		var lean: float = sin(_elapsed * TAU / 4.0 + float(i) * 1.7) * deg_to_rad(1.5)
		# Each operator faces the nearest console: level 3's left operator
		# looks left and the right operator looks right; lower levels face right.
		var facing: float = -1.0 if _building.current_level == 3 and i == 0 else 1.0
		draw_set_transform(stations[i], lean, Vector2(facing, 1.0))
		draw_texture_rect(SCIENTIST, Rect2(-17, -82, 34, 82), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
