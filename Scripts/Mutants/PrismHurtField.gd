extends Node2D
## Cosmetic hurt-only facet burst behind Prism; center is estimated.
var dimensions := Vector2(600, 720)
var elapsed: float = 0.0
func setup(size: Vector2) -> void:
	dimensions = size
	visible = false
func sample(animation_state: String, at: float) -> void:
	visible = animation_state == "hurt"
	elapsed = at
	queue_redraw()
func _draw() -> void:
	var fade: float = 1.0 - smoothstep(.05, .7, elapsed)
	if fade <= 0.0:
		return
	var w: float = dimensions.x
	var center := Vector2(w * .08, -dimensions.y * .55)
	for i in range(16):
		var angle: float = float(i) * TAU / 16.0 + elapsed * .4
		var ray := Vector2.from_angle(angle)
		var point: Vector2 = center + ray * w * (.12 + elapsed * (.18 + float(i % 3) * .03))
		var normal: Vector2 = ray.orthogonal()
		var length: float = w * .025 * fade
		var width: float = w * .008 * fade
		var color := Color.from_hsv(float(i) / 16.0, .6, 1.0, fade * .7)
		draw_colored_polygon(PackedVector2Array([point + ray * length, point + normal * width, point - ray * length, point - normal * width]), color)
	for segment in range(8):
		var angle: float = float(segment) * TAU / 8.0 + elapsed * .5
		var color := Color.from_hsv(float(segment) / 8.0, .65, 1.0, fade * .4)
		draw_arc(center, w * (.16 + elapsed * .18), angle, angle + .48, 10, color, maxf(1.0, w * .003), true)
