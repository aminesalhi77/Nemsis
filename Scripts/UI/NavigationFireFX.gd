extends Control
## Presentation-only deterministic embers and transition flames.
var transition := false
var intensity := 0.0
var elapsed := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed = fmod(elapsed + delta, 600.0)
	queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if transition:
		var amount := clampf(intensity, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.018, 0.005, amount * 0.96))
		for i in range(18):
			var x := (float(i) + 0.5) * size.x / 18.0
			var width := size.x / 18.0 * 1.5
			var height := size.y * amount * (0.35 + 0.25 * absf(sin(elapsed * 8.0 + i)))
			draw_colored_polygon(PackedVector2Array([Vector2(x - width, size.y), Vector2(x, size.y - height), Vector2(x + width, size.y)]), Color(1.0, 0.27, 0.035, amount * 0.7))
	else:
		var pulse := 0.035 + 0.015 * sin(elapsed * 1.8)
		draw_circle(Vector2(size.x * 0.04, size.y * 0.9), minf(size.x, size.y) * 0.32, Color(1.0, 0.25, 0.03, pulse))
		draw_circle(Vector2(size.x * 0.96, size.y * 0.85), minf(size.x, size.y) * 0.28, Color(1.0, 0.36, 0.06, pulse))
		for i in range(34):
			var x := fmod(float(i * 173) + sin(elapsed * 0.7 + i) * 18.0, maxf(1.0, size.x))
			var y := size.y - fmod(float(i * 83) + elapsed * (12.0 + float(i % 4) * 5.0), maxf(1.0, size.y))
			var alpha := 0.22 + 0.18 * sin(elapsed * 2.0 + i)
			draw_circle(Vector2(x, y), 1.2 + float(i % 3) * 0.6, Color(1.0, 0.47, 0.12, alpha))
