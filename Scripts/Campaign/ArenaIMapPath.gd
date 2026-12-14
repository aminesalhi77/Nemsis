extends Control
## Decorative path for the preview. It is not an unlock/progression indicator.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var points := PackedVector2Array()
	for i in range(10):
		var row := i / 5
		var column := i % 5 if row == 0 else 4 - i % 5
		var x := (float(column) + 0.5) * size.x / 5.0
		var y := size.y * (0.34 if row == 0 else 0.70) + sin(float(i) * 1.7) * size.y * 0.04
		points.append(Vector2(x, y))
	# Serpentine order keeps sequential nodes adjacent instead of a diagonal
	# jump at the end of the first row.
	for i in range(points.size() - 1):
		draw_line(points[i], points[i + 1], Color(0.08, 0.04, 0.03, 0.8), 8.0, true)
		draw_line(points[i], points[i + 1], Color(1.0, 0.56, 0.19, 0.65), 2.0, true)
