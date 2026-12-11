extends Node2D
## Core glow, sparks and the self-maintenance gear; all sampled by rig time.
var gear_mode: bool = false
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0
var power: float = 1.0

func sample(time: float, motion: String, at: float, level: float) -> void:
	clock = time
	state = motion
	elapsed = at
	power = level
	queue_redraw()

func _draw() -> void:
	if gear_mode:
		_draw_gear()
		return
	var pulse: float = (.7 + .3 * sin(clock * 3.2)) * power
	var center := Vector2(50, -70)
	for i in range(4, 0, -1):
		draw_circle(center, 12.0 + i * 8.0, Color(.1, .85, 1.0, .018 * pulse))
	var spark_amount: float = .28
	if state == "hurt":
		spark_amount = 1.0 - smoothstep(.08, .8, elapsed)
	elif state.begins_with("attack"):
		spark_amount = smoothstep(.1, .75, elapsed) * (1.0 - smoothstep(1.0, 1.8, elapsed))
	elif state == "defeat":
		spark_amount = (1.0 - smoothstep(.5, 2.3, elapsed)) * .7
	for i in range(6):
		var phase: float = fposmod(clock * (1.0 + i * .08) + i * .21, 1.0)
		var angle: float = i * TAU / 6.0 + sin(clock * 3.0 + i) * .4
		var start: Vector2 = center + Vector2.from_angle(angle) * (23.0 + phase * 18.0)
		var end: Vector2 = start + Vector2.from_angle(angle) * (4.0 + phase * 8.0)
		draw_line(start, end, Color(.54, .95, 1.0, sin(phase * PI) * spark_amount * power * .75), 1.5, true)

func _draw_gear() -> void:
	if state != "flex":
		return
	var visible_amount: float = smoothstep(.25, .8, elapsed) * (1.0 - smoothstep(4.0, 4.85, elapsed))
	if visible_amount <= .001:
		return
	var lift: float = sin(clampf((elapsed - .8) / 3.0, 0.0, 1.0) * PI)
	var center := Vector2(35.0 + 8.0 * sin(elapsed * 2.0), -40.0 - 52.0 * lift)
	var radius: float = 17.0 * visible_amount
	var points := PackedVector2Array()
	for i in range(24):
		var r: float = radius * (1.0 if i % 3 == 0 else .78)
		points.append(center + Vector2.from_angle(elapsed * 2.5 + i * TAU / 24.0) * r)
	draw_colored_polygon(points, Color(.61, .47, .29, visible_amount))
	draw_circle(center, radius * .55, Color(.83, .74, .55, visible_amount))
	draw_circle(center, radius * .28, Color(.22, .23, .25, visible_amount))
	draw_circle(center + Vector2(-radius * .16, -radius * .16), radius * .1, Color(.82, .96, 1.0, visible_amount))
