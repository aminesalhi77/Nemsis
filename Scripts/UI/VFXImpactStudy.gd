extends Control
## Isolated attack timing study. Procedurally drawn; not wired to combat.
## Seconds are a starting point for visual review, not approved game timing.
const CONTACT := 0.30
const DURATION := 0.90
var elapsed := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _process(delta: float) -> void:
	if elapsed < DURATION:
		elapsed = minf(elapsed + maxf(delta, 0.0), DURATION)
		queue_redraw()

func _draw() -> void:
	var center := size * Vector2(0.55, 0.52)
	var scale_factor := minf(size.x, size.y) / 500.0
	if scale_factor <= 0.0:
		return
	if elapsed < CONTACT:
		var charge := elapsed / CONTACT
		var radius := lerpf(95.0, 30.0, charge) * scale_factor
		for i in range(8):
			var angle := TAU * float(i) / 8.0 + charge * 0.45
			var direction := Vector2.from_angle(angle)
			draw_line(center + direction * radius, center + direction * (radius + 20.0 * scale_factor), Color(1.0, 0.42, 0.06, charge * 0.8), 2.5 * scale_factor, true)
		return
	var t := (elapsed - CONTACT) / (DURATION - CONTACT)
	if t >= 1.0:
		return
	var fade := pow(1.0 - t, 1.8)
	var burst := 1.0 - pow(1.0 - minf(t * 3.0, 1.0), 3.0)
	var r := lerpf(12.0, 110.0, burst) * scale_factor
	# The bright core is very brief; the rings and fragments decay afterwards.
	draw_circle(center, (8.0 + 23.0 * (1.0 - minf(t * 8.0, 1.0))) * scale_factor, Color(1.0, 0.93, 0.55, maxf(0.0, 1.0 - t * 8.0)))
	draw_arc(center, r, -2.6, 1.0, 48, Color(1.0, 0.50, 0.09, fade), 5.0 * scale_factor * (1.0 - t * 0.7), true)
	draw_arc(center, r * 0.72, 0.6, 3.8, 36, Color(1.0, 0.77, 0.32, fade * 0.85), 2.5 * scale_factor, true)
	for i in range(12):
		var angle := TAU * float(i) / 12.0 + 0.18 * sin(float(i) * 9.0)
		var direction := Vector2.from_angle(angle)
		var distance := (20.0 + (85.0 + float(i % 4) * 15.0) * (1.0 - pow(1.0 - t, 2.0))) * scale_factor
		var point := center + direction * distance + Vector2(0.0, 30.0 * t * t * scale_factor)
		var length := (7.0 + float(i % 3) * 5.0) * (1.0 - t * 0.6) * scale_factor
		draw_line(point - direction * length, point + direction * length, Color(1.0, 0.38 + 0.1 * float(i % 3), 0.04, fade), (2.0 + float(i % 2)) * scale_factor, true)
