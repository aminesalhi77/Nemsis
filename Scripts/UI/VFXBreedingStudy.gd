extends Control
## Isolated visual studies; no breeding, larva, inventory or save mutation.
## 0 transfer, 1 mixing, 2 incubation, 3 activation, 4 progress, 5 cancel.
const COUNT := 24
const DETAIL_COUNT := 12
const DURATION := 1.8
var style := 0
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_breeding_motes"):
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
	var t := clampf(elapsed / DURATION, 0.0, 1.0)
	var envelope := maxf(0.0, sin(PI * t))
	var center := size * Vector2(0.5, 0.51)
	var radius := 155.0 * unit
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_breeding_motes", t, style, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(t)
	if style == 0:
		# Two parent streams converge, each with its own curved trail.
		for side: float in [-1.0, 1.0]:
			var previous := center + Vector2(side * radius * 0.9, 0.0)
			for segment: int in range(1, 25):
				var u := float(segment) / 24.0
				var p := center + Vector2(side * (1.0 - u) * 0.9, -0.20 * sin(PI * u)) * radius
				var tint := Color(0.35, 0.85, 1.0, envelope * 0.4) if side < 0 else Color(0.95, 0.48, 0.95, envelope * 0.4)
				draw_line(previous, p, tint, 2.0 * unit, true)
				previous = p
	elif style == 1:
		# Counter-rotating arcs tighten during mixing.
		for ring: int in range(3):
			var r := radius * (0.26 + 0.12 * float(ring))
			var angle := t * (3.0 if ring % 2 == 0 else -3.0) + float(ring)
			draw_arc(center, r, angle, angle + PI * 0.8, 48, Color(0.6, 0.75, 1.0, envelope * 0.55), 2.5 * unit, true)
	elif style == 2:
		# A breathing chamber halo: intentionally not a larva image.
		var pulse := 0.46 + 0.045 * sin(t * TAU * 2.0)
		draw_set_transform(center, 0.0, Vector2(0.8, 1.0))
		draw_circle(Vector2.ZERO, radius * pulse, Color(0.3, 0.75, 0.95, envelope * 0.08))
		draw_arc(Vector2.ZERO, radius * pulse, 0.0, TAU, 64, Color(0.45, 0.92, 1.0, envelope * 0.7), 3.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
	elif style == 3:
		# A low energy ring lights the chamber before a rising column.
		draw_set_transform(center + Vector2(0.0, 0.55 * radius), 0.0, Vector2(1.0, 0.27))
		draw_arc(Vector2.ZERO, radius * (0.25 + 0.5 * t), 0.0, TAU, 48, Color(0.4, 0.86, 1.0, envelope * 0.75), 3.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
		for lane: int in range(5):
			var x := (float(lane) - 2.0) * 0.15 * radius
			var top := 0.55 - minf(t * 1.8, 1.0) * 1.1
			draw_line(center + Vector2(x, 0.55 * radius), center + Vector2(x, top * radius), Color(0.35, 0.8, 1.0, envelope * 0.3), (5.0 - float(lane % 2)) * unit, true)
	elif style == 4:
		# A sequential progress arc and counter-rotating inner tick.
		draw_arc(center, radius * 0.56, -PI * 0.5, -PI * 0.5 + TAU * t, 64, Color(0.4, 0.92, 1.0, envelope * 0.85), 4.0 * unit, true)
		var a := -PI * 0.5 - t * TAU
		draw_arc(center, radius * 0.43, a, a + PI * 0.35, 24, Color(0.88, 0.73, 1.0, envelope * 0.7), 2.0 * unit, true)
	elif style == 5:
		# Cancellation disperses outward and dims, without suggesting a hatch.
		var r := radius * (0.25 + t * 0.55)
		for arc: int in range(4):
			var angle := TAU * float(arc) / 4.0 + t * 0.4
			draw_arc(center, r, angle, angle + 0.7, 18, Color(0.7, 0.64, 0.85, envelope * 0.45), 2.0 * unit, true)
	elif style == 6:
		# Arrival: descending arcs fold around a neutral empty center.
		for arc: int in range(3):
			var angle := TAU * float(arc) / 3.0 + t * 2.0
			draw_arc(center, radius * (0.65 - t * 0.25), angle, angle + 1.0, 24, Color(0.65, 0.95, 1.0, envelope * 0.75), 3.0 * unit, true)
	elif style == 7:
		# Hatch light and splitting outline only: no placeholder larva artwork.
		var opening := 0.12 * radius * t
		for side: float in [-1.0, 1.0]:
			var c := center + Vector2(side * opening, 0)
			var start := -PI * 0.5 if side > 0 else PI * 0.5
			draw_set_transform(c, 0.0, Vector2(0.72, 1.0))
			draw_arc(Vector2.ZERO, radius * 0.36, start, start + PI, 32, Color(0.7, 0.95, 1.0, envelope), 3.0 * unit, true)
			draw_set_transform(Vector2.ZERO)
	elif style == 9:
		# Completion indicator: a short sequential ring resolves into a check.
		var reveal := clampf(t / 0.4, 0.0, 1.0)
		var fade := minf(1.0, (1.0 - t) * 4.0)
		draw_arc(center, radius * 0.38, -PI * 0.5, -PI * 0.5 + TAU * reveal, 64, Color(0.45, 0.95, 0.8, fade * 0.85), 3.0 * unit, true)
		var check := clampf((t - 0.25) / 0.3, 0.0, 1.0)
		var a := center + Vector2(-22, 0) * unit
		var b := center + Vector2(-6, 15) * unit
		var c := center + Vector2(25, -18) * unit
		draw_line(a, a.lerp(b, minf(check * 2.0, 1.0)), Color(0.8, 1.0, 0.9, fade), 4.0 * unit, true)
		if check > 0.5:
			draw_line(b, b.lerp(c, (check - 0.5) * 2.0), Color(0.8, 1.0, 0.9, fade), 4.0 * unit, true)
	else:
		# Neutral reveal rays; real rarity colors remain gameplay-defined.
		for i: int in range(8):
			var dir := Vector2.from_angle(TAU * float(i) / 8.0 + t * 0.3)
			draw_line(center + dir * radius * 0.25, center + dir * radius * (0.35 + 0.25 * envelope), Color(0.88, 0.86, 1.0, envelope * 0.7), 2.0 * unit, true)
	var details := PackedFloat32Array()
	if _native and _native.has_method("sample_breeding_details"):
		details = _native.call("sample_breeding_details", t, style, DETAIL_COUNT)
	if details.size() != DETAIL_COUNT * 4:
		details = _fallback_details(t)
	_draw_details(center, radius, unit, t, details)
	for i: int in range(COUNT):
		var j := i * 4
		var point := center + Vector2(motes[j], motes[j + 1]) * radius
		var alpha := motes[j + 2]
		var r := 4.0 * unit * motes[j + 3]
		if style == 0:
			var tint := Color(0.55, 0.95, 1.0, alpha) if i % 2 == 0 else Color(1.0, 0.65, 0.95, alpha)
			draw_circle(point, r, tint)
		elif style == 1:
			var axis := Vector2.from_angle(t * 4.0 + float(i)) * r
			var side := axis.orthogonal() * 0.6
			var diamond := PackedVector2Array([point + axis, point + side, point - axis, point - side])
			var tint := Color(0.45, 0.88, 1.0, alpha) if i % 2 == 0 else Color(1.0, 0.55, 0.9, alpha)
			draw_colored_polygon(diamond, tint)
		elif style == 2:
			draw_arc(point, r * (1.0 + 0.25 * sin(t * 9.0 + i)), 0.0, TAU, 16, Color(0.65, 0.95, 1.0, alpha), 1.5 * unit, true)
		elif style == 3:
			draw_line(point + Vector2(0, r), point - Vector2(0, r * 2.0), Color(0.62, 0.96, 1.0, alpha), 2.0 * unit, true)
		elif style == 4:
			var tangent := (point - center).normalized().orthogonal()
			draw_line(point - tangent * r, point + tangent * r, Color(0.75, 0.9, 1.0, alpha), 2.0 * unit, true)
		elif style == 5:
			draw_circle(point, r * (1.0 - 0.55 * t), Color(0.72, 0.66, 0.83, alpha * 0.65))
		elif style == 6:
			draw_circle(point, r * 0.7, Color(0.65, 0.95, 1.0, alpha))
		elif style == 7:
			var axis := Vector2.from_angle(TAU * float(i) / COUNT + t * 2.0) * r
			var side := axis.orthogonal() * 0.5
			draw_colored_polygon(PackedVector2Array([point + axis * 1.4, point + side, point - axis, point - side]), Color(0.8, 0.96, 1.0, alpha))
		else:
			draw_line(point - Vector2(r, 0), point + Vector2(r, 0), Color(0.9, 0.85, 1.0, alpha), 1.6 * unit, true)
			draw_line(point - Vector2(0, r), point + Vector2(0, r), Color(0.9, 0.85, 1.0, alpha), 1.6 * unit, true)

# Godot draws these marks; positions, fade and scale come from the native kernel
# when available, or the independent GDScript fallback on older builds.
func _draw_details(center: Vector2, radius: float, unit: float, t: float, details: PackedFloat32Array) -> void:
	for i: int in range(DETAIL_COUNT):
		var j := i * 4
		var p := center + Vector2(details[j], details[j + 1]) * radius
		var a := details[j + 2] * 0.65
		var r := (3.0 + 3.0 * details[j + 3]) * unit
		match style:
			0:
				var dir := Vector2(1.0 if i % 2 == 0 else -1.0, -0.25).normalized()
				var color := Color(0.48, 0.88, 1.0, a) if i % 2 == 0 else Color(1.0, 0.62, 0.92, a)
				draw_line(p - dir * r, p + dir * r, color, 1.6 * unit, true)
			1:
				var color := Color(0.5, 0.9, 1.0, a) if i % 2 == 0 else Color(1.0, 0.6, 0.9, a)
				draw_arc(p, r, t * 3.0, t * 3.0 + PI, 12, color, 1.4 * unit, true)
			2:
				draw_arc(p, r * (0.7 + 0.25 * sin(t * 8.0 + i)), 0.0, TAU, 14, Color(0.7, 0.97, 1.0, a), 1.3 * unit, true)
			3:
				draw_line(p + Vector2(0, r), p - Vector2(0, r * 1.5), Color(0.68, 0.94, 1.0, a), 1.5 * unit, true)
			4:
				var tangent := (p - center).normalized().orthogonal()
				draw_line(p - tangent * r, p + tangent * r, Color(0.75, 0.93, 1.0, a), 1.4 * unit, true)
			5:
				draw_circle(p, r * 0.45, Color(0.72, 0.66, 0.83, a * 0.65))
			6:
				draw_line(p + Vector2(0, -r), p + Vector2(0, r), Color(0.76, 0.98, 1.0, a), 1.5 * unit, true)
				draw_line(p - Vector2(r * 0.6, 0), p + Vector2(r * 0.6, 0), Color(0.76, 0.98, 1.0, a), unit, true)
			7:
				var side := 1.0 if i % 2 != 0 else -1.0
				draw_colored_polygon(PackedVector2Array([p + Vector2(side * r, 0), p + Vector2(0, -r * 0.5), p - Vector2(side * r * 0.6, 0), p + Vector2(0, r * 0.5)]), Color(0.78, 0.96, 1.0, a))
			8:
				draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color(0.9, 0.86, 1.0, a), 1.2 * unit, true)
				draw_line(p - Vector2(0, r), p + Vector2(0, r), Color(0.9, 0.86, 1.0, a), 1.2 * unit, true)
			9:
				var side := 1.0 if i % 2 != 0 else -1.0
				draw_line(p, p + Vector2(side * r, -r), Color(0.68, 1.0, 0.87, a), 1.5 * unit, true)

func _fallback_details(t: float) -> PackedFloat32Array:
	var values := PackedFloat32Array()
	for i: int in range(DETAIL_COUNT):
		var seed := float(i) / float(DETAIL_COUNT - 1)
		var life := fposmod(t * 0.9 + seed * 0.85, 1.0)
		var side := 1.0 if i % 2 != 0 else -1.0
		var angle := seed * TAU
		var p := Vector2.ZERO
		match style:
			0: p = Vector2(side * (0.98 - 0.85 * life), -0.12 * sin(PI * life) + (seed - 0.5) * 0.24)
			1: p = Vector2(side * 0.32 * sin(angle * 2.0 + t * 5.0), 0.48 - 0.96 * seed)
			2: p = Vector2(cos(angle + t) * (0.35 + 0.16 * life), sin(angle + t) * (0.45 + 0.12 * life))
			3: p = Vector2((seed - 0.5) * 0.72, 0.60 - life * 1.12)
			4: p = Vector2(cos(angle + t * 2.0) * 0.72, sin(angle + t * 2.0) * 0.54)
			5: p = Vector2(cos(angle) * (0.15 + life * 0.68), sin(angle) * (0.15 + life * 0.46) + life * life * 0.25)
			6: p = Vector2(side * (0.56 - 0.38 * life), -0.75 + life * 0.60)
			7: p = Vector2(side * (0.18 + life * 0.58), (seed - 0.5) * 0.42 + life * life * 0.22)
			8: p = Vector2(cos(angle + t * 2.5) * (0.30 + 0.20 * life), 0.38 - life * 0.9)
			9: p = Vector2(side * (0.22 + life * 0.47), 0.32 - life * 0.8 + 0.05 * sin(angle))
		values.append_array(PackedFloat32Array([p.x, p.y, sin(PI * t) * sin(PI * life), 0.65 + 0.12 * float(i % 3)]))
	return values

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(COUNT):
		var seed := float(i) / float(COUNT - 1)
		var life := fposmod(t * 1.1 + seed * 0.9, 1.0)
		var side := 1.0 if i % 2 != 0 else -1.0
		var point := Vector2.ZERO
		if style == 0:
			point = Vector2(side * (1.0 - life) * 0.9, -0.20 * sin(PI * life) + (seed - 0.5) * 0.18)
		elif style == 1:
			var angle := seed * 4.0 * PI + t * 4.5 + float(i % 2) * PI
			var r := 0.58 - 0.30 * life
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.6 + 0.45 - life * 0.9)
		elif style == 2:
			var angle := seed * TAU + t * 1.5
			var r := 0.35 + 0.38 * life
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.8)
		elif style == 3:
			point = Vector2((float(i % 6) - 2.5) * 0.19 + sin(t * 4.0 + float(i)) * 0.025, 0.65 - life * 1.2)
		elif style == 4:
			var angle := seed * TAU + t * 3.0
			point = Vector2(cos(angle) * 0.68, sin(angle) * 0.45)
		elif style == 5:
			var angle := seed * TAU + t * 0.8
			var r := 0.18 + t * 0.7
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.65 + t * t * 0.18)
		elif style == 6:
			var angle := seed * TAU + t * 2.0
			var r := 0.7 - 0.4 * life
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.6 + 0.35 - 0.7 * life)
		elif style == 7:
			var angle := seed * TAU
			var r := 0.15 + 0.7 * t
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.8 + t * t * 0.25)
		elif style == 9:
			var angle := seed * TAU + t * 1.1
			var r := 0.27 + 0.38 * t
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.55 - t * 0.28)
		else:
			var angle := seed * 4.0 * PI + t * 3.0
			point = Vector2(cos(angle) * (0.38 + 0.1 * sin(t * PI)), 0.55 - life * 1.1 + sin(angle) * 0.1)
		var life_fade := 1.0 if style in [4, 5, 7] else sin(PI * life)
		result.append_array(PackedFloat32Array([point.x, point.y, sin(PI * t) * life_fade, 0.75 + 0.15 * float(i % 3)]))
	return result
