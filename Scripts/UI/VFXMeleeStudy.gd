extends Control
## Lab-only melee motion studies. No image, gameplay state or combat hooks.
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
		draw_arc(center, (50.0 - anticipation * 30.0) * unit, -2.0, 1.0, 32, Color(1.0, 0.6, 0.25, anticipation * 0.6), 2.0 * unit, true)
		return
	var t := clampf((elapsed - WINDUP) / (DURATION - WINDUP), 0.0, 1.0)
	var strokes := 2 if style == 2 else 3
	var radius := 135.0 * unit
	for stroke in range(strokes):
		var path := PackedFloat32Array()
		if _native:
			path = _native.call("sample_melee_path", t, style, stroke, COUNT)
		if path.size() != COUNT * 4:
			path = _fallback(t, stroke)
		for i in range(1, COUNT):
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
	var flash := maxf(0.0, 1.0 - t * 9.0)
	draw_circle(center, 11.0 * unit * flash, Color(1.0, 0.95, 0.7, flash * 0.8))
	if style == 4:
		# Impact fragments launch and settle, rather than a larger recolored slash.
		var fade := pow(1.0 - t, 2.0)
		for i in range(8):
			var angle := PI + PI * float(i) / 7.0
			var p := center + Vector2.from_angle(angle) * (20.0 + 75.0 * t) * unit + Vector2(0, 45.0 * t * t) * unit
			draw_line(p, p + Vector2.from_angle(angle) * 10.0 * unit, Color(1.0, 0.48, 0.12, fade), 3.0 * unit, true)
	elif style == 5:
		# Low ellipse and debris keep the stomp grounded.
		var fade := pow(1.0 - t, 1.8)
		draw_set_transform(center + Vector2(0, radius * 0.4), 0.0, Vector2(1.0, 0.25))
		draw_arc(Vector2.ZERO, (20.0 + 130.0 * t) * unit, 0.0, TAU, 48, Color(0.88, 0.6, 0.3, fade), 4.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
	elif style == 6:
		# Sharp radial sparks show a brief metallic deflection.
		var fade := pow(1.0 - t, 3.0)
		for i in range(7):
			var direction := Vector2.from_angle(-1.5 + float(i) * 0.5)
			var p := center + direction * (18.0 + 70.0 * t) * unit
			draw_line(p, p + direction * 11.0 * unit, Color(0.85, 0.96, 1.0, fade), 2.0 * unit, true)
	elif style == 7:
		var fade := pow(1.0 - t, 2.0)
		for i in range(6):
			var y := (float(i) - 2.5) * 8.0 * unit
			var x := (25.0 + 65.0 * t) * unit
			draw_line(center + Vector2(x - 20.0 * unit, y), center + Vector2(x, y), Color(1.0, 0.58, 0.2, fade), 2.0 * unit, true)
	elif style == 8:
		draw_set_transform(center, t * 1.4, Vector2(1.0, 0.6))
		draw_arc(Vector2.ZERO, (65.0 + 25.0 * t) * unit, -PI, PI * 0.6, 48, Color(0.75, 0.9, 1.0, pow(1.0 - t, 2.0)), 3.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
	elif style == 9:
		var ground := center + Vector2(0, radius * 0.5)
		draw_set_transform(ground, 0.0, Vector2(1.0, 0.25))
		draw_arc(Vector2.ZERO, (10.0 + t * 115.0) * unit, 0.0, TAU, 48, Color(1.0, 0.72, 0.35, pow(1.0 - t, 2.0)), 4.0 * unit, true)
		draw_set_transform(Vector2.ZERO)

func _fallback(t: float, stroke: int) -> PackedFloat32Array:
	var output := PackedFloat32Array()
	var start := float(stroke) * 0.13 if style == 2 else 0.0
	var phase := clampf((t - start) / (1.0 - start), 0.0, 1.0)
	var tip := minf(phase * 3.2, 1.0)
	var fade := (1.0 - phase) * (1.0 - phase)
	for i in range(COUNT):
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
