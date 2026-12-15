extends Control
## Procedural melee motion studies. No image, damage or game-state mutation.
const COUNT := 40
const WINDUP := 0.18
const DURATION := 0.76
var style := 0 # claw, crescent, cross-cut, thrust, heavy, stomp, deflection, punch, sweep, falling
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_melee_path"):
			_native = candidate
	queue_redraw()

func _process(delta: float) -> void:
	if elapsed < DURATION:
		elapsed = minf(elapsed + maxf(delta, 0.0), DURATION)
		queue_redraw()

func _draw() -> void:
	var unit := minf(size.x, size.y) / 500.0
	if unit <= 0.0 or elapsed >= DURATION:
		return
	var center := size * Vector2(0.52, 0.5)
	if elapsed < WINDUP:
		var anticipation := elapsed / WINDUP
		_draw_anticipation(center, unit, anticipation)
		return
	var t := clampf((elapsed - WINDUP) / (DURATION - WINDUP), 0.0, 1.0)
	var strokes := 2 if style == 2 else 3
	var radius := 135.0 * unit
	for stroke: int in range(strokes):
		var path := PackedFloat32Array()
		if _native:
			path = _native.call("sample_melee_path", t, style, stroke, COUNT)
		if path.size() != COUNT * 4:
			path = _fallback(t, stroke)
		for i: int in range(1, COUNT):
			var j := i * 4
			var opacity := minf(path[j + 2], path[j - 2])
			if opacity <= 0.0:
				continue
			var a := center + Vector2(path[j - 4], path[j - 3]) * radius
			var b := center + Vector2(path[j], path[j + 1]) * radius
			var thickness := (2.5 + path[j + 3] * 5.0) * unit
			var glow := Color(1.0, 0.23, 0.04, opacity * 0.20)
			var core := Color(1.0, 0.78, 0.42, opacity * (0.75 if stroke > 0 else 1.0))
			if style == 4:
				thickness *= 1.55
				glow = Color(1.0, 0.12, 0.02, opacity * 0.18)
			elif style == 5:
				core = Color(0.9, 0.63, 0.32, opacity * 0.85)
			elif style == 6:
				glow = Color(0.25, 0.65, 1.0, opacity * 0.2)
				core = Color(0.75, 0.92, 1.0, opacity * 0.9)
			elif style == 7:
				thickness *= 1.25
				core = Color(1.0, 0.68, 0.3, opacity * 0.9)
			elif style == 8:
				core = Color(0.85, 0.95, 1.0, opacity * 0.8)
			elif style == 9:
				thickness *= 1.4
				core = Color(1.0, 0.85, 0.52, opacity * 0.9)
			draw_line(a, b, glow, thickness * 2.7, true)
			draw_line(a, b, core, thickness, true)
	# The falling strike reaches its ground endpoint later than the mid-stroke cuts.
	var contact := 0.31 if style == 9 else 0.16
	var contact_point := center
	if style == 5:
		contact_point += Vector2(0, radius * 0.4)
	elif style == 9:
		contact_point += Vector2(0, radius * 0.5)
	elif style == 1:
		contact_point += Vector2(radius * 0.5, 0)
	elif style == 6:
		contact_point += Vector2(radius * 0.22, 0)
	var flash := _contact_pulse(t, contact)
	if style == 2:
		flash = maxf(flash, _contact_pulse(t, 0.27) * 0.8)
	draw_circle(contact_point, 11.0 * unit * flash, Color(1.0, 0.95, 0.7, flash * 0.8))
	var release_start := contact - 0.02
	var release := clampf((t - release_start) / (1.0 - release_start), 0.0, 1.0)
	if t < release_start:
		return
	if style == 0:
		# Three tapered scratches break into small drifting fragments.
		var fade := pow(1.0 - release, 2.4)
		for i: int in range(5):
			var direction := Vector2.from_angle(-0.9 + float(i) * 0.35)
			var p := center + direction * (18.0 + release * (35.0 + float(i % 2) * 18.0)) * unit
			draw_line(p, p + direction * (4.0 + float(i % 3) * 2.0) * unit, Color(1.0, 0.62, 0.26, fade * 0.8), 1.6 * unit, true)
	elif style == 1:
		# A narrow inner crescent follows the blade rather than a second flash.
		var fade := pow(1.0 - release, 2.0)
		draw_arc(center + Vector2(-18, 0) * unit, (53.0 + 12.0 * release) * unit, -1.25, 1.25, 36, Color(1.0, 0.86, 0.65, fade * 0.55), 1.4 * unit, true)
	elif style == 2:
		# Alternating sparks reinforce the delayed second cut.
		for i: int in range(4):
			var start := 0.16 + float(i % 2) * 0.11
			if t < start:
				continue
			var phase := clampf((t - start) / 0.42, 0.0, 1.0)
			var dir := Vector2.from_angle(PI * 0.25 + float(i) * PI * 0.5)
			var p := center + dir * (18.0 + phase * 60.0) * unit
			draw_line(p, p + dir * 8.0 * unit, Color(1.0, 0.75, 0.40, pow(1.0 - phase, 2.0) * 0.8), 1.5 * unit, true)
	elif style == 3:
		# Compressed forward streaks and an open contact bracket imply thrust.
		var fade := pow(1.0 - release, 2.5)
		for side: float in [-1.0, 1.0]:
			var p := center + Vector2((25.0 + release * 45.0) * unit, side * 15.0 * unit)
			draw_line(p - Vector2(16.0 * unit, 0), p, Color(1.0, 0.8, 0.5, fade * 0.7), 1.7 * unit, true)
	elif style == 4:
		# Impact fragments launch and settle, rather than a larger recolored slash.
		var fade := pow(1.0 - release, 2.0)
		for i: int in range(8):
			var angle := PI + PI * float(i) / 7.0
			var p := center + Vector2.from_angle(angle) * (20.0 + 75.0 * release) * unit + Vector2(0, 45.0 * release * release) * unit
			draw_line(p, p + Vector2.from_angle(angle) * 10.0 * unit, Color(1.0, 0.48, 0.12, fade), 3.0 * unit, true)
	elif style == 5:
		# Low ellipse and debris keep the stomp grounded.
		var fade := pow(1.0 - release, 1.8)
		draw_set_transform(center + Vector2(0, radius * 0.4), 0.0, Vector2(1.0, 0.25))
		draw_arc(Vector2.ZERO, (20.0 + 130.0 * release) * unit, 0.0, TAU, 48, Color(0.88, 0.6, 0.3, fade), 4.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
	elif style == 6:
		# Sharp radial sparks show a brief metallic deflection.
		var fade := pow(1.0 - release, 3.0)
		for i: int in range(7):
			var direction := Vector2.from_angle(-1.5 + float(i) * 0.5)
			var p := center + direction * (18.0 + 70.0 * release) * unit
			draw_line(p, p + direction * 11.0 * unit, Color(0.85, 0.96, 1.0, fade), 2.0 * unit, true)
	elif style == 7:
		var fade := pow(1.0 - release, 2.0)
		for i: int in range(6):
			var y := (float(i) - 2.5) * 8.0 * unit
			var x := (25.0 + 65.0 * release) * unit
			draw_line(center + Vector2(x - 20.0 * unit, y), center + Vector2(x, y), Color(1.0, 0.58, 0.2, fade), 2.0 * unit, true)
	elif style == 8:
		draw_set_transform(center, release * 1.4, Vector2(1.0, 0.6))
		draw_arc(Vector2.ZERO, (65.0 + 25.0 * release) * unit, -PI, PI * 0.6, 48, Color(0.75, 0.9, 1.0, pow(1.0 - release, 2.0)), 3.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
	elif style == 9:
		var ground := center + Vector2(0, radius * 0.5)
		draw_set_transform(ground, 0.0, Vector2(1.0, 0.25))
		draw_arc(Vector2.ZERO, (10.0 + release * 115.0) * unit, 0.0, TAU, 48, Color(1.0, 0.72, 0.35, pow(1.0 - release, 2.0)), 4.0 * unit, true)
		draw_set_transform(Vector2.ZERO)

# Contact pulses are bounded and deliberately brief, purely for this preview.
func _contact_pulse(t: float, contact: float) -> float:
	if t < contact:
		return 0.0
	return maxf(0.0, 1.0 - (t - contact) / 0.10)

func _draw_anticipation(center: Vector2, unit: float, charge: float) -> void:
	var opacity := charge * 0.55
	var size_px := (50.0 - 22.0 * charge) * unit
	match style:
		0:
			# Claw: three hooked marks gather toward the contact zone.
			for i: int in range(3):
				var offset := (float(i) - 1.0) * 12.0 * unit
				draw_line(center + Vector2(-size_px, offset - 10.0 * unit), center + Vector2(-size_px * 0.5, offset), Color(1.0, 0.55, 0.23, opacity), 2.0 * unit, true)
		1:
			draw_arc(center, size_px, -1.9, -0.4, 24, Color(1.0, 0.75, 0.42, opacity), 2.0 * unit, true)
		2:
			for side: float in [-1.0, 1.0]:
				var p := center + Vector2(-size_px, side * size_px * 0.55)
				draw_line(p, p + Vector2(12.0, -side * 8.0) * unit, Color(1.0, 0.67, 0.32, opacity), 2.0 * unit, true)
		3:
			for side: float in [-1.0, 1.0]:
				var p := center + Vector2(-size_px, side * 10.0 * unit)
				draw_line(p - Vector2(14.0 * unit, 0), p, Color(1.0, 0.74, 0.4, opacity), 2.0 * unit, true)
		4:
			for side: float in [-1.0, 1.0]:
				var p := center + Vector2(side * 18.0 * unit, -size_px)
				draw_line(p, p + Vector2(0, 14.0 * unit), Color(1.0, 0.48, 0.2, opacity), 3.0 * unit, true)
		5:
			draw_set_transform(center + Vector2(0, 52.0 * unit), 0.0, Vector2(1.0, 0.25))
			draw_arc(Vector2.ZERO, size_px, 0.0, TAU, 32, Color(0.85, 0.62, 0.34, opacity), 2.0 * unit, true)
			draw_set_transform(Vector2.ZERO)
		6:
			draw_arc(center, size_px, -0.9, 0.9, 24, Color(0.55, 0.85, 1.0, opacity), 2.0 * unit, true)
		7:
			for i: int in range(3):
				var y := (float(i) - 1.0) * 12.0 * unit
				draw_line(center + Vector2(-size_px - 12.0 * unit, y), center + Vector2(-size_px, y), Color(1.0, 0.62, 0.28, opacity), 2.5 * unit, true)
		8:
			draw_set_transform(center, -charge, Vector2(1.0, 0.6))
			draw_arc(Vector2.ZERO, size_px, PI, TAU * 0.9, 32, Color(0.72, 0.9, 1.0, opacity), 2.0 * unit, true)
			draw_set_transform(Vector2.ZERO)
		9:
			draw_line(center + Vector2(0, -size_px - 20.0 * unit), center + Vector2(0, -size_px), Color(1.0, 0.78, 0.42, opacity), 3.0 * unit, true)

func _fallback(t: float, stroke: int) -> PackedFloat32Array:
	var output := PackedFloat32Array()
	var start := float(stroke) * 0.13 if style == 2 else 0.0
	var phase := clampf((t - start) / (1.0 - start), 0.0, 1.0)
	var tip := minf(phase * 3.2, 1.0)
	var fade := (1.0 - phase) * (1.0 - phase)
	for i: int in range(COUNT):
		var u := float(i) / float(COUNT - 1)
		var p := Vector2.ZERO
		if style == 0:
			p = Vector2((u - 0.5) * 1.25 + float(stroke - 1) * 0.18, (u - 0.5) * 0.95 + float(stroke - 1) * 0.20 - sin(u * PI) * 0.12)
		elif style == 1:
			var angle := -1.45 + u * 2.9
			p = Vector2(cos(angle) * 0.75 - 0.25 + float(stroke) * 0.035, sin(angle) * 0.75)
		elif style == 2:
			p = Vector2((u - 0.5) * 1.3, (u - 0.5) * (-1.1 if stroke == 1 else 1.1))
		elif style == 3:
			p = Vector2((u - 0.5) * 1.6, float(stroke - 1) * 0.12 * (1.0 - u) + sin(u * PI) * 0.04)
		elif style == 4:
			p = Vector2(float(stroke - 1) * 0.13 + sin(u * PI) * 0.16, (u - 0.5) * 1.3)
		elif style == 5:
			var angle := u * TAU
			var r := 0.32 + 0.12 * float(stroke) + 0.25 * phase
			p = Vector2(cos(angle) * r, 0.40 + sin(angle) * r * 0.28)
		elif style == 6:
			var angle := -1.1 + u * 2.2
			var r := 0.42 + float(stroke) * 0.09
			p = Vector2(cos(angle) * r - 0.2, sin(angle) * r)
		elif style == 7:
			p = Vector2((u - 0.5) * 1.1, float(stroke - 1) * 0.14 + sin(u * PI) * 0.09)
		elif style == 8:
			var angle := u * TAU + phase * 1.4
			var r := 0.42 + float(stroke) * 0.1
			p = Vector2(cos(angle) * r, sin(angle) * r * 0.6)
		else:
			p = Vector2(float(stroke - 1) * 0.13 + sin(u * PI) * 0.08, -0.9 + 1.4 * u)
		output.append_array(PackedFloat32Array([p.x, p.y, fade if phase > 0.0 and u <= tip else 0.0, 0.3 + 0.7 * sin(u * PI)]))
	return output
