extends Node2D
## Separate, subtle fixture glows. Approximate source-pixel coordinates; art
## itself is unchanged. These are ambient indicators, not active-job signals.
const LIGHTS := {
	1: [Vector2(672, 467), Vector2(739, 467)],
	2: [Vector2(679, 523), Vector2(739, 523)],
	3: [Vector2(534, 479), Vector2(880, 479)],
}
var _elapsed := 0.0
var _redraw := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = not _building.is_ghost and LIGHTS.has(_building.current_level)
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	position = Vector2(origin.x * mirrored, origin.y)
	scale = Vector2(mirrored, 1.0)
	_elapsed += maxf(0.0, delta)
	_redraw += maxf(0.0, delta)
	if _redraw >= 0.08:
		_redraw = fmod(_redraw, 0.08)
		queue_redraw()

func _draw() -> void:
	if not _building or not LIGHTS.has(_building.current_level):
		return
	var lights: Array = LIGHTS[_building.current_level]
	for i in range(lights.size()):
		var pulse: float = 0.5 + 0.5 * sin(_elapsed * 1.3 + float(i) * 1.8)
		draw_circle(lights[i], 9.0, Color(0.40, 1.0, 0.55, 0.025 + 0.025 * pulse))
		draw_circle(lights[i], 3.0, Color(0.65, 1.0, 0.70, 0.12 + 0.10 * pulse))
