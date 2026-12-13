extends Control
## Presentation only: restrained floating particles behind all interactive UI.
## Positions use a repeatable pattern, never the gameplay random generator.
const COUNT := 24
const REDRAW_INTERVAL := 0.05
var _time := 0.0
var _redraw := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time = fposmod(_time + maxf(delta, 0.0), 3600.0)
	_redraw += maxf(delta, 0.0)
	if _redraw >= REDRAW_INTERVAL:
		_redraw = fmod(_redraw, REDRAW_INTERVAL)
		queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	for i in range(COUNT):
		var phase: float = fposmod(float(i) * 0.371 + _time * (0.012 + float(i % 4) * 0.003), 1.0)
		var x: float = fposmod(float(i) * 0.618 + 0.02 * sin(_time * 0.23 + i), 1.0)
		var fade: float = smoothstep(0.0, 0.15, phase) * (1.0 - smoothstep(0.80, 1.0, phase))
		var position_px := Vector2(size.x * x, size.y * (1.0 - phase))
		draw_circle(position_px, 1.0 + float(i % 3) * 0.55, Color(0.38, 0.95, 0.72, 0.14 * fade))
