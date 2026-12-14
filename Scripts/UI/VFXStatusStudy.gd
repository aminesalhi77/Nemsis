extends Control
## Lab-only healing, shields, buffs and poison studies. No game state.
const COUNT := 16
const DURATION := 1.15
var style := 0
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_status_motes"):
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
	var center := size * Vector2(0.5, 0.53)
	var radius := 115.0 * unit
	var alpha := maxf(0.0, sin(PI * t))
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_status_motes", t, style, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(t)
	if style == 0:
		# Expanding ground ring and rising points around the recipient.
		var ring := (0.30 + 0.45 * t) * radius
		draw_set_transform(center, 0.0, Vector2(1.0, 0.35))
		draw_arc(Vector2.ZERO, ring, 0.0, TAU, 48, Color(0.22, 1.0, 0.62, alpha * 0.7), 3.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
		var cross_size := 16.0 * unit * sin(PI * t)
		draw_line(center + Vector2(-cross_size, 0), center + Vector2(cross_size, 0), Color(0.75, 1.0, 0.75, alpha), 4.0 * unit, true)
		draw_line(center + Vector2(0, -cross_size), center + Vector2(0, cross_size), Color(0.75, 1.0, 0.75, alpha), 4.0 * unit, true)
	elif style == 1:
		# Arc segments assemble towards the recipient instead of a static icon.
		var shield_radius := radius * (0.80 - 0.18 * t)
		for i in range(3):
			var start := float(i) * TAU / 3.0 + t * 1.4
			draw_arc(center, shield_radius, start, start + 1.3, 28, Color(0.35, 0.8, 1.0, alpha * 0.9), 4.0 * unit, true)
		draw_circle(center, shield_radius * 0.8, Color(0.15, 0.52, 1.0, alpha * 0.08))
	elif style == 2:
		# The shield flashes, then angular fragments fly outward and fall.
		var flash := maxf(0.0, 1.0 - t * 8.0)
		draw_arc(center, radius * (0.55 + t * 0.35), 0.0, TAU, 40, Color(0.7, 0.95, 1.0, flash), 5.0 * unit, true)
	elif style == 3:
		# Rising blades signal increased attack.
		for i in range(3):
			var x := (float(i) - 1.0) * 25.0 * unit
			var base := center + Vector2(x, (45.0 - 55.0 * t) * unit)
			draw_line(base + Vector2(-10.0, 0) * unit, base + Vector2(0, -12.0) * unit, Color(1.0, 0.52, 0.12, alpha), 3.0 * unit, true)
			draw_line(base + Vector2(0, -12.0) * unit, base + Vector2(10.0, 0) * unit, Color(1.0, 0.8, 0.35, alpha), 3.0 * unit, true)
	elif style == 4:
		# A rotating segmented barrier closes into a compact defensive ring.
		for i in range(6):
			var angle := TAU * float(i) / 6.0 - t * 2.5
			draw_arc(center, radius * 0.7, angle, angle + 0.65, 12, Color(0.45, 0.75, 1.0, alpha), 5.0 * unit, true)
	elif style == 5:
		# Low, diffuse vapor under rising poison bubbles.
		draw_circle(center + Vector2(0, 35.0 * unit), radius * (0.45 + 0.12 * sin(t * PI)), Color(0.32, 0.72, 0.08, alpha * 0.10))
	elif style == 6:
		# Shifting narrow flame tongues; no static fire artwork.
		for i in range(7):
			var x := (float(i) - 3.0) * 12.0 * unit
			var base := center + Vector2(x, 56.0 * unit)
			var lean := sin(t * 15.0 + float(i) * 2.4) * 10.0 * unit
			var height := (25.0 + 22.0 * (0.5 + 0.5 * sin(t * 11.0 + float(i)))) * unit
			var flame := PackedVector2Array([base + Vector2(-11.0 * unit, 0), base + Vector2(lean, -height), base + Vector2(11.0 * unit, 0)])
			draw_colored_polygon(flame, Color(1.0, 0.22 + 0.05 * float(i % 3), 0.01, alpha * 0.55))
	elif style == 7:
		# Crystalline shell grows outward, then dissolves.
		for i in range(6):
			var angle := TAU * float(i) / 6.0
			var dir := Vector2.from_angle(angle)
			var tip := center + dir * radius * (0.45 + 0.25 * t)
			draw_line(center + dir * radius * 0.25, tip, Color(0.7, 0.95, 1.0, alpha * 0.8), 2.5 * unit, true)
			draw_line(tip, tip - dir * 18.0 * unit + dir.orthogonal() * 9.0 * unit, Color(0.5, 0.85, 1.0, alpha * 0.8), 2.0 * unit, true)
	else:
		# Small orbiting stars above the head rather than a screen flash.
		draw_arc(center + Vector2(0, -radius * 0.7), radius * 0.65, 0.0, TAU, 48, Color(1.0, 0.85, 0.3, alpha * 0.4), 1.5 * unit, true)
	for i in range(COUNT):
		var j := i * 4
		var point := center + Vector2(motes[j], motes[j + 1]) * radius
		var a := motes[j + 2]
		var r := (4.0 + 2.0 * motes[j + 3]) * unit
		if style == 0:
			draw_line(point + Vector2(-r, 0), point + Vector2(r, 0), Color(0.45, 1.0, 0.7, a), 1.8 * unit, true)
			draw_line(point + Vector2(0, -r), point + Vector2(0, r), Color(0.8, 1.0, 0.85, a), 1.8 * unit, true)
		elif style == 1:
			draw_circle(point, r * 0.65, Color(0.7, 0.95, 1.0, a))
		elif style == 2:
			var rotation := TAU * float(i) / COUNT + t * (4.0 + float(i % 3))
			var axis := Vector2.from_angle(rotation) * r
			var side := axis.orthogonal() * 0.55
			var shard := PackedVector2Array([point + axis * 1.5, point + side, point - axis, point - side])
			draw_colored_polygon(shard, Color(0.42, 0.8, 1.0, a * 0.8))
		elif style == 3:
			draw_line(point + Vector2(0, r), point - Vector2(0, r * 1.8), Color(1.0, 0.4, 0.06, a), 2.4 * unit, true)
		elif style == 4:
			var axis := (point - center).normalized() * r
			draw_line(point - axis, point + axis, Color(0.6, 0.88, 1.0, a), 3.0 * unit, true)
		elif style == 5:
			draw_arc(point, r, 0.0, TAU, 16, Color(0.66, 0.95, 0.18, a * 0.8), 1.8 * unit, true)
			draw_circle(point + Vector2(-r * 0.3, -r * 0.3), r * 0.18, Color(0.88, 1.0, 0.55, a))
		elif style == 6:
			draw_line(point + Vector2(0, r), point - Vector2(0, r * 1.5), Color(1.0, 0.5, 0.05, a), 2.3 * unit, true)
		elif style == 7:
			var axis := (point - center).normalized() * r
			var side := axis.orthogonal() * 0.5
			draw_colored_polygon(PackedVector2Array([point + axis * 1.7, point + side, point - axis, point - side]), Color(0.65, 0.93, 1.0, a * 0.8))
		elif i % 4 == 0:
			var points := PackedVector2Array()
			for corner in range(8):
				var angle := TAU * float(corner) / 8.0 + t * 2.0
				points.append(point + Vector2.from_angle(angle) * r * (1.4 if corner % 2 == 0 else 0.4))
			draw_colored_polygon(points, Color(1.0, 0.86, 0.3, a))

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i in range(COUNT):
		var angle := TAU * float(i) / COUNT
		var point := Vector2.ZERO
		if style == 0:
			var phase := angle + t * 5.0
			point = Vector2(cos(phase) * (0.34 + 0.10 * sin(float(i) * 3.0)), 0.8 - t * 1.6 + sin(phase) * 0.17)
		elif style == 1:
			angle += t * 1.4
			var r := 1.0 - 0.42 * t
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.75)
		elif style == 2:
			var r := 0.55 + 0.85 * (1.0 - (1.0 - t) * (1.0 - t))
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.75 + 0.32 * t * t)
		elif style == 3:
			point = Vector2((float(i % 4) - 1.5) * 0.25 + sin(t * 8.0 + float(i)) * 0.04, 0.75 - t * (1.4 + float(i % 3) * 0.12))
		elif style == 4:
			angle -= t * 2.5
			point = Vector2(cos(angle) * 0.68, sin(angle) * 0.48)
		elif style == 5:
			var life := fposmod(t + float(i) * 0.137, 1.0)
			point = Vector2(sin(angle + t * 3.0) * (0.3 + float(i % 3) * 0.1), 0.65 - life * 1.3)
		elif style == 6:
			var life := fposmod(t * 1.3 + float(i) * 0.137, 1.0)
			point = Vector2(sin(angle * 1.7 + t * 5.0) * (0.25 + float(i % 3) * 0.09), 0.7 - life * 1.4)
		elif style == 7:
			var r := 0.45 + 0.38 * t
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.85)
		else:
			angle += t * 6.0
			point = Vector2(cos(angle) * 0.65, -0.7 + sin(angle) * 0.18)
		var life_fade := 1.0
		if style == 5:
			life_fade = sin(PI * fposmod(t + float(i) * 0.137, 1.0))
		elif style == 6:
			life_fade = sin(PI * fposmod(t * 1.3 + float(i) * 0.137, 1.0))
		result.append_array(PackedFloat32Array([point.x, point.y, maxf(0.0, sin(PI * t)) * life_fade, 0.7 + float(i % 3) * 0.2]))
	return result
