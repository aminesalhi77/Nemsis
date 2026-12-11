extends Node2D
## Core glints and a floating personality crystal on the rig's sampled clock.
## The foreground mode is positioned in master-image coordinates by the rig.
var foreground: bool = false
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0
var light_level: float = 1.0

func sample(time: float, motion: String, at: float, level: float) -> void:
	clock = time
	state = motion
	elapsed = at
	light_level = level
	queue_redraw()

func _draw() -> void:
	if foreground:
		_draw_crystal()
		return
	var center := Vector2(40, -15)
	var pulse: float = (.72 + .28 * sin(clock * 2.5)) * light_level
	for i in range(4, 0, -1):
		draw_circle(center, 9.0 + i * 8.0, Color(.7, .8, 1.0, .018 * pulse))
	var intensity: float = .25
	if state == "hurt":
		intensity = 1.0 - smoothstep(.05, .8, elapsed)
	elif state.begins_with("attack"):
		intensity = smoothstep(.1, .7, elapsed) * (1.0 - smoothstep(1.1, 1.9, elapsed))
	for i in range(7):
		var phase: float = fposmod(clock * (.6 + i * .03) + i * .19, 1.0)
		var angle: float = i * TAU / 7.0 + clock * .5
		var point: Vector2 = center + Vector2.from_angle(angle) * (18.0 + phase * 40.0)
		var hue: float = fposmod(i / 7.0 + clock * .05, 1.0)
		var color := Color.from_hsv(hue, .65, 1.0, sin(phase * PI) * intensity * light_level * .75)
		draw_circle(point, 2.0 + (i % 2), color)
		draw_line(point + Vector2(-4, 0), point + Vector2(4, 0), color, 1.1, true)

func _draw_crystal() -> void:
	if state != "flex":
		return
	var visible_amount: float = smoothstep(.25, .8, elapsed) * (1.0 - smoothstep(4.1, 4.85, elapsed))
	if visible_amount <= .001:
		return
	var point := Vector2(385.0 + 16.0 * sin(elapsed * 2.0), 410.0 - 45.0 * sin(clampf((elapsed - .7) / 3.2, 0.0, 1.0) * PI))
	var radius: float = 18.0 * visible_amount
	var angle: float = elapsed * 1.8
	var top: Vector2 = point + Vector2(0, -radius * 1.4).rotated(angle)
	var right: Vector2 = point + Vector2(radius, 0).rotated(angle)
	var bottom: Vector2 = point + Vector2(0, radius * 1.4).rotated(angle)
	var left: Vector2 = point + Vector2(-radius, 0).rotated(angle)
	draw_colored_polygon(PackedVector2Array([top, right, bottom]), Color(.45, .84, 1.0, .85 * visible_amount))
	draw_colored_polygon(PackedVector2Array([top, bottom, left]), Color(1.0, .42, .78, .85 * visible_amount))
	var arc_amount: float = smoothstep(1.4, 2.2, elapsed) * (1.0 - smoothstep(3.2, 4.0, elapsed))
	for i in range(6):
		var color := Color.from_hsv(float(i) / 6.0, .75, 1.0, .65 * arc_amount * visible_amount)
		var angle_a: float = PI * 1.05 + i * PI * .14
		draw_arc(point, 35.0 + i * 2.0, angle_a, angle_a + PI * .55, 20, color, 2.0, true)
