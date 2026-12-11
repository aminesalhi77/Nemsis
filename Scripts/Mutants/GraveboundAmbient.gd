extends Node2D
## Shared-clock grave dust, wisps and a mischievous personality spirit.
## Master-image coordinates; foreground and background sample the same time.
var foreground: bool = false
var clock: float = 0.0
var state: String = "idle"
var elapsed: float = 0.0
var power: float = 1.0

func sample(time: float, motion: String, at: float, energy: float) -> void:
	clock = time
	state = motion
	elapsed = at
	power = energy
	queue_redraw()

func _draw() -> void:
	if foreground:
		_draw_personality()
		return
	for i in range(14):
		var phase: float = fposmod(clock * (.16 + .015 * (i % 4)) + i * .19, 1.0)
		var spread: float = 130.0 + 35.0 * (1.0 - power)
		var point := Vector2(425.0 + sin(i * 4.7 + clock * .65) * spread, 620.0 - phase * 430.0)
		if state == "hurt":
			point += Vector2.from_angle(i * TAU / 14.0) * 45.0 * sin(clampf(elapsed / .9, 0.0, 1.0) * PI)
		var alpha: float = sin(phase * PI) * .3 * power
		var radius: float = 4.0 + float(i % 3) * 2.0
		draw_circle(point, radius * 2.2, Color(.18, .04, .26, alpha * .18))
		draw_circle(point, radius, Color(.5, .14, .67, alpha * .55))
		if i % 4 == 0:
			draw_circle(point, radius * .25, Color(.85, .5, 1.0, alpha))
	var dust_strength: float = .15
	if state == "hurt":
		dust_strength = 1.0 - smoothstep(.05, .8, elapsed)
	elif state.begins_with("attack"):
		dust_strength = smoothstep(.45, .8, elapsed) * (1.0 - smoothstep(1.1, 2.0, elapsed))
	elif state == "defeat":
		dust_strength = smoothstep(.9, 1.3, elapsed) * (1.0 - smoothstep(1.5, 2.8, elapsed))
	for i in range(9):
		var phase: float = fposmod(clock * (.3 + .02 * (i % 3)) + i * .21, 1.0)
		var pos := Vector2(425 + (i - 4.0) * (12.0 + phase * 6.0), 900.0 - phase * 25.0)
		draw_circle(pos, 4.0 + phase * 10.0, Color(.44, .38, .3, dust_strength * sin(phase * PI) * .22))

func _draw_personality() -> void:
	if state != "flex":
		return
	var visibility: float = smoothstep(.25, .8, elapsed) * (1.0 - smoothstep(4.1, 4.85, elapsed))
	if visibility <= .001:
		return
	var angle: float = elapsed * 2.0
	var orbit := Vector2(235.0 + cos(angle) * 65.0, 170.0 + sin(angle) * 40.0)
	var approach: float = smoothstep(1.3, 2.7, elapsed)
	var back: float = smoothstep(3.1, 4.4, elapsed)
	var point: Vector2 = orbit.lerp(Vector2(690, 520), approach).lerp(Vector2(230, 175), back)
	var radius: float = (14.0 + 2.0 * sin(clock * 7.0)) * visibility
	draw_circle(point, radius * 2.4, Color(.4, .08, .6, .15 * visibility))
	draw_circle(point, radius, Color(.22, .06, .31, .9 * visibility))
	draw_circle(point + Vector2(-radius * .3, 0), radius * .15, Color(.85, .6, 1.0, visibility))
	draw_circle(point + Vector2(radius * .3, 0), radius * .15, Color(.85, .6, 1.0, visibility))
	for i in range(3):
		var trailing: Vector2 = point + Vector2(-18.0 - i * 11.0, sin(clock * 4.0 + i) * 8.0)
		draw_circle(trailing, radius * (.52 - i * .11), Color(.4, .11, .54, visibility * (.45 - i * .1)))
