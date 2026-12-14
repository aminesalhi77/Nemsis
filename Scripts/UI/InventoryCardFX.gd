extends Control
## Presentation-only rarity motes, independent of item data and input.
var tint := Color("c46cff")
var _time := 0.0
var _redraw := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_time = fposmod(_time + maxf(delta, 0.0), 300.0)
	_redraw += maxf(delta, 0.0)
	if _redraw >= 1.0 / 30.0:
		_redraw = 0.0
		queue_redraw()

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 1.6)
	draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(tint.r, tint.g, tint.b, 0.35 + pulse * 0.25), false, 2.0)
	for i in range(20):
		var x := fposmod(float(i * 73 + 17), 101.0) / 101.0
		var progress := fposmod(_time * (0.045 + float(i % 4) * 0.007) + float(i) * 0.137, 1.0)
		var pos := Vector2(size.x * (0.08 + x * 0.84) + sin(_time + float(i)) * 3.0, size.y * (0.95 - progress * 0.9))
		var alpha := sin(progress * PI) * 0.6
		draw_circle(pos, 1.0 + float(i % 3) * 0.6, Color(tint.r, tint.g, tint.b, alpha))
