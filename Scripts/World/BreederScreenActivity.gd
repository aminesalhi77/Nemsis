extends Node2D
## Visual-only monitor activity, in the source artwork's pixel coordinates.
## The polygons and alignment are approximate and require PC visual review.
## This is ambient screen motion, not an indication of an active breeding job.
const SCREEN_POLYGONS := {
	1: [[Vector2(671, 475), Vector2(736, 475), Vector2(736, 503), Vector2(671, 503)]],
	2: [[Vector2(681, 530), Vector2(735, 530), Vector2(735, 561), Vector2(681, 561)]],
	3: [
		[Vector2(532, 483), Vector2(607, 512), Vector2(593, 551), Vector2(513, 526)],
		[Vector2(800, 511), Vector2(876, 482), Vector2(895, 527), Vector2(815, 553)],
	],
}
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = not _building.is_ghost and SCREEN_POLYGONS.has(_building.current_level)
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

## Bilinear interpolation keeps moving marks inside each four-corner panel.
func _point(corners: Array, u: float, v: float) -> Vector2:
	var top: Vector2 = corners[0].lerp(corners[1], u)
	var bottom: Vector2 = corners[3].lerp(corners[2], u)
	return top.lerp(bottom, v)

func _draw() -> void:
	if not _building or _building.is_ghost or not SCREEN_POLYGONS.has(_building.current_level):
		return
	var panels: Array = SCREEN_POLYGONS[_building.current_level]
	for index in range(panels.size()):
		var panel: Array = panels[index]
		var phase: float = fposmod(_elapsed / 3.8 + float(index) * 0.31, 1.0)
		var scan: float = 0.15 + 0.7 * phase
		var fade: float = sin(phase * PI) * 0.32
		draw_line(_point(panel, 0.13, scan), _point(panel, 0.87, scan), Color(0.35, 1.0, 0.62, fade), 1.5, true)
		# Four short asynchronous data traces, each remaining inside the glass.
		for row in range(4):
			var v: float = 0.24 + float(row) * 0.16
			var intensity: float = 0.10 + 0.25 * (0.5 + 0.5 * sin(_elapsed * 1.8 + float(row) * 1.9 + float(index)))
			var end_u: float = 0.38 + 0.30 * (0.5 + 0.5 * sin(_elapsed * 0.8 + float(row)))
			draw_line(_point(panel, 0.18, v), _point(panel, end_u, v), Color(0.45, 1.0, 0.70, intensity), 1.2, true)
