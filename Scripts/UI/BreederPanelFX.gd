extends Control
## Faint scanner passes over the roster frame, behind its labels and cards.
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
	if size.x < 40.0 or size.y < 40.0:
		return
	var t: float = fposmod(_time / 7.0, 1.0)
	var y: float = lerpf(12.0, size.y - 12.0, t)
	var fade: float = sin(t * PI)
	draw_line(Vector2(16.0, y), Vector2(size.x - 16.0, y), Color(0.35, 0.95, 0.78, 0.075 * fade), 2.0, true)
