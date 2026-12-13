extends Node2D
## Visual-only low-opacity bubbles descend into each pad during a real job.
## Must remain hidden while previewing or while no live breeding state exists.
const PAD_CENTERS := {
	1: [Vector2(500, 310), Vector2(900, 430)],
	2: [Vector2(490, 405), Vector2(922, 405)],
	3: [Vector2(426, 407), Vector2(979, 407)],
}
var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = not _building.is_ghost and PAD_CENTERS.has(_building.current_level) and _building.has_method("is_breeding_active") and bool(_building.call("is_breeding_active"))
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
	if not visible or not _building or _building.is_ghost or not PAD_CENTERS.has(_building.current_level):
		return
	var pads: Array = PAD_CENTERS[_building.current_level]
	for side in range(pads.size()):
		for i in range(6):
			var t: float = fposmod(_elapsed / 2.4 + float(i) / 6.0 + float(side) * 0.17, 1.0)
			var fade: float = smoothstep(0.0, 0.17, t) * (1.0 - smoothstep(0.80, 1.0, t))
			var x: float = sin(float(i) * 2.4 + _elapsed * 0.9) * 9.0
			# Y increases toward the ground pad: DNA is being absorbed downwards.
			var p: Vector2 = pads[side] + Vector2(x, -43.0 + 43.0 * t)
			var radius: float = 2.5 + float(i % 3) * 0.8
			draw_circle(p, radius, Color(0.30, 1.0, 0.38, 0.13 * fade))
			draw_arc(p, radius, 0.0, TAU, 12, Color(0.54, 1.0, 0.52, 0.38 * fade), 1.0, true)
