extends RefCounted
## Shared lab-only accent renderer and fallback; never awards or mutates state.
const COUNT := 12

static func draw_accents(canvas: Control, native: RefCounted, progress: float, style: int, center: Vector2, extent: float, unit: float, tint: Color) -> void:
	var samples := PackedFloat32Array()
	if native and native.has_method("sample_reward_details"):
		samples = native.call("sample_reward_details", progress, style, COUNT)
	if samples.size() != COUNT * 4:
		samples = fallback(progress, style)
	for i: int in range(COUNT):
		var j := i * 4
		var p := center + Vector2(samples[j], samples[j + 1]) * extent
		var a := samples[j + 2] * 0.65
		var r := (3.0 + samples[j + 3] * 3.0) * unit
		var c := Color(tint, a)
		match style:
			0: # coin streaks converge toward the collection direction
				canvas.draw_line(p - Vector2(r, -r), p + Vector2(r, -r), c, 1.5 * unit, true)
			1: # DNA rungs have alternating colors
				var color := Color(0.45, 0.95, 0.8, a) if i % 2 == 0 else Color(0.75, 0.62, 1.0, a)
				canvas.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), color, 1.5 * unit, true)
			2: # XP glints spin around the rising center
				var axis := Vector2.from_angle(progress * 3.0 + i) * r
				canvas.draw_line(p - axis, p + axis, c, 1.3 * unit, true)
			3: # level-up arrows travel upward
				canvas.draw_line(p + Vector2(-r, r * 0.5), p - Vector2(0, r), c, 1.4 * unit, true)
				canvas.draw_line(p - Vector2(0, r), p + Vector2(r, r * 0.5), c, 1.4 * unit, true)
			4: # unlock brackets move apart
				var side := 1.0 if i % 2 != 0 else -1.0
				canvas.draw_line(p + Vector2(0, -r), p + Vector2(side * r, 0), c, 1.4 * unit, true)
				canvas.draw_line(p + Vector2(side * r, 0), p + Vector2(0, r), c, 1.4 * unit, true)
			5: # common compact circles
				canvas.draw_arc(p, r * 0.6, 0.0, TAU, 12, c, 1.4 * unit, true)
			6: # rare radial flecks
				var direction := (p - center).normalized()
				canvas.draw_line(p - direction * r, p + direction * r, c, 1.6 * unit, true)
			7: # epic facets along the spiral
				canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.55, 0), p + Vector2(0, r), p - Vector2(r * 0.55, 0)]), c)
			8: # boss victory confetti drifts down
				var direction := Vector2.from_angle(progress * 3.0 + float(i)) * r
				canvas.draw_line(p - direction, p + direction, c, 2.0 * unit, true)
			9: # daily offer frame glints remain outside the mock card
				canvas.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), c, 1.3 * unit, true)
				canvas.draw_line(p - Vector2(0, r), p + Vector2(0, r), c, 1.3 * unit, true)

static func fallback(progress: float, style: int) -> PackedFloat32Array:
	var values := PackedFloat32Array()
	for i: int in range(COUNT):
		var seed := float(i) / float(COUNT - 1)
		var life := fposmod(progress * 0.82 + seed * 0.91, 1.0)
		var angle := seed * TAU
		var side := 1.0 if i % 2 != 0 else -1.0
		var p := Vector2.ZERO
		match style:
			0: p = Vector2(cos(angle) * 0.35 * (1.0 - life) + 0.7 * life * life, sin(angle) * 0.35 * (1.0 - life) - 0.6 * life * life)
			1: p = Vector2(side * 0.25 * sin(angle * 2.0 + progress * 4.0), 0.48 - seed * 0.96 - life * 0.15)
			2: p = Vector2(cos(angle + progress * 2.0) * (0.25 + 0.35 * life), sin(angle + progress * 2.0) * (0.25 + 0.35 * life) * 0.6 - life * 0.25)
			3: p = Vector2((seed - 0.5) * 0.90, 0.55 - life * 1.12)
			4: p = Vector2(side * (0.25 + life * 0.46), (seed - 0.5) * 0.85)
			5: p = Vector2(cos(angle + progress) * (0.22 + life * 0.3), sin(angle + progress) * (0.22 + life * 0.3))
			6: p = Vector2(cos(angle) * (0.18 + life * 0.65), sin(angle) * (0.18 + life * 0.65) * 0.75)
			7: p = Vector2(cos(angle * 2.0 + progress * 3.0) * (0.52 - 0.15 * life), 0.50 - life * 1.0)
			8: p = Vector2((seed - 0.5) * 1.1 + sin(progress * 4.0 + float(i)) * 0.04, -0.55 + life * 1.05)
			9: p = Vector2(side * (0.4 + 0.28 * life), (seed - 0.5) * 0.86 - 0.15 * life)
		values.append_array(PackedFloat32Array([p.x, p.y, sin(PI * progress) * sin(PI * life), 0.7 + 0.12 * float(i % 3)]))
	return values
