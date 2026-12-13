extends Control
## Procedural pad indicators; all positions are source-art coordinates and are
## independent of job state mutation. Low-opacity particles never hide the rig.
const PADS := {
	1: [Vector2(500, 310), Vector2(900, 430)],
	2: [Vector2(490, 405), Vector2(922, 405)],
	3: [Vector2(426, 407), Vector2(979, 407)],
}
const REDRAW_INTERVAL := 0.05
var _texture: Texture2D
var _level := 1
var _present: Array = [false, false]
var _working := false
var _time := 0.0
var _redraw := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func configure(texture: Texture2D, level: int) -> void:
	_texture = texture
	_level = clampi(level, 1, 3)
	queue_redraw()

func set_indicators(present: Array, working: bool) -> void:
	_present = [bool(present[0]), bool(present[1])] if present.size() == 2 else [false, false]
	_working = working
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time = fposmod(_time + maxf(delta, 0.0), 3600.0)
	_redraw += maxf(delta, 0.0)
	if _redraw >= REDRAW_INTERVAL:
		_redraw = fmod(_redraw, REDRAW_INTERVAL)
		queue_redraw()

func _draw() -> void:
	if not _texture or size.x <= 0.0 or size.y <= 0.0:
		return
	var source: Vector2 = _texture.get_size()
	if source.x <= 0.0 or source.y <= 0.0:
		return
	var factor: float = minf(size.x / source.x, size.y / source.y)
	var origin: Vector2 = (size - source * factor) * 0.5
	for side in range(2):
		var center: Vector2 = origin + PADS[_level][side] * factor
		var pulse: float = 0.5 + 0.5 * sin(_time * 1.6 + float(side) * 1.4)
		var opacity: float = (0.10 + 0.06 * pulse) if _present[side] else (0.035 + 0.025 * pulse)
		draw_set_transform(center, 0.0, Vector2(factor, factor * 0.34))
		draw_arc(Vector2.ZERO, 72.0, 0.0, TAU, 48, Color(0.44, 1.0, 0.42, opacity), 4.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _working and _present[side]:
			for i in range(4):
				var t: float = fposmod(_time / 2.5 + float(i) / 4.0 + float(side) * 0.17, 1.0)
				var fade: float = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.8, 1.0, t))
				var point: Vector2 = center + Vector2(sin(float(i) * 2.3 + _time) * 8.0 * factor, (-32.0 + t * 32.0) * factor)
				draw_circle(point, maxf(1.0, 3.0 * factor), Color(0.35, 1.0, 0.44, 0.18 * fade))
