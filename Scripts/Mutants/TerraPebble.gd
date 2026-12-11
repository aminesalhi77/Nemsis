extends Node2D
## Small faceted rock follows Terra's fist; the shared clock makes seeking exact.
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0

func sample(time: float, motion: String, at: float) -> void:
	clock = time
	state = motion
	elapsed = at
	queue_redraw()

func _draw() -> void:
	if state != "flex":
		return
	var visibility: float = smoothstep(.2, .65, elapsed) * (1.0 - smoothstep(3.25, 3.95, elapsed))
	if visibility <= .001:
		return
	var toss: float = sin(clampf((elapsed - .65) / 2.4, 0.0, 1.0) * PI)
	var point := Vector2(105.0 + 10.0 * sin(elapsed * 3.0), -65.0 - 55.0 * toss)
	var radius: float = 17.0 * visibility
	var angle: float = elapsed * 2.2
	var points := PackedVector2Array()
	for i in range(7):
		var extent: float = radius * (1.0 if i % 2 == 0 else .82)
		points.append(point + Vector2.from_angle(angle + i * TAU / 7.0) * extent)
	draw_colored_polygon(points, Color(.34, .27, .19, visibility))
	var face := PackedVector2Array([points[0], points[1], points[2], point + Vector2(-3, -4)])
	draw_colored_polygon(face, Color(.7, .58, .4, visibility))
	draw_line(points[0], points[1], Color(.85, .77, .55, visibility * .7), 1.4, true)
