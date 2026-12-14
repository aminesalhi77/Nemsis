extends RefCounted
## Lab-only secondary UI accents. No real control, item or save is changed.
const COUNT := 10

static func draw_accents(canvas: Control, native: RefCounted, t: float, style: int, center: Vector2, unit: float) -> void:
	var samples := PackedFloat32Array()
	if native and native.has_method("sample_ui_details"):
		samples = native.call("sample_ui_details", t, style, COUNT)
	if samples.size() != COUNT * 4:
		samples = fallback(t, style)
	for i: int in range(COUNT):
		var j := i * 4
		var p := center + Vector2(samples[j] * 130.0, samples[j + 1] * 100.0) * unit
		var a := samples[j + 2] * 0.5
		var r := (2.0 + samples[j + 3] * 2.0) * unit
		var color := Color(1.0, 0.48, 0.38, a) if style == 6 else Color(0.75, 0.9, 1.0, a)
		match style:
			0: # hover glint crosses the top edge
				canvas.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color(1.0, 0.86, 0.55, a), 1.4 * unit, true)
			1: # press accents move inward
				var dir := (center - p).normalized()
				canvas.draw_line(p - dir * r, p + dir * r, Color(1.0, 0.78, 0.46, a), 1.4 * unit, true)
			2: # confirmation short radial strokes around the check
				var dir := (p - (center + Vector2(0, -65.0 * unit))).normalized()
				canvas.draw_line(p, p + dir * r, Color(0.68, 1.0, 0.78, a), 1.4 * unit, true)
			3: # tab glints track the selection underline
				canvas.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), Color(1.0, 0.83, 0.5, a), 1.4 * unit, true)
			4: # panel arrival flecks travel upwards along its sides
				canvas.draw_line(p + Vector2(0, r), p - Vector2(0, r), color, 1.4 * unit, true)
			5: # panel dismissal flecks travel down and away
				canvas.draw_circle(p, r * 0.5, color)
			6: # unavailable marks remain restrained and brief
				canvas.draw_line(p - Vector2(r, r), p + Vector2(r, r), color, 1.4 * unit, true)
			7: # tooltip trailing glints, away from mock text
				canvas.draw_line(p - Vector2(r, 0), p + Vector2(r, 0), color, 1.2 * unit, true)
			8: # pickup small converging arcs
				canvas.draw_arc(p, r, t * 2.0, t * 2.0 + PI, 12, color, 1.2 * unit, true)
			9: # placement outward contact ticks
				var dir := (p - center).normalized()
				canvas.draw_line(p - dir * r, p + dir * r, color, 1.4 * unit, true)

static func fallback(progress: float, style: int) -> PackedFloat32Array:
	var values := PackedFloat32Array()
	for i: int in range(COUNT):
		var seed := float(i) / float(COUNT - 1)
		var life := fposmod(progress * 0.85 + seed * 0.88, 1.0)
		var angle := seed * TAU
		var side := 1.0 if i % 2 != 0 else -1.0
		var p := Vector2.ZERO
		match style:
			0: p = Vector2(-0.9 + life * 1.8, -0.37 + side * 0.04)
			1: p = Vector2(side * (0.95 - life * 0.3), (seed - 0.5) * 0.55)
			2: p = Vector2(cos(angle) * (0.20 + life * 0.55), -0.65 + sin(angle) * (0.20 + life * 0.55) * 0.7)
			3: p = Vector2(-1.1 + life * 0.8, 0.28 + side * 0.035)
			4: p = Vector2(side * (1.02 - life * 0.10), 0.80 - life * 1.50)
			5: p = Vector2(side * (0.92 + life * 0.13), -0.65 + life * 1.40)
			6: p = Vector2(cos(angle) * 0.65 + sin(progress * 24.0) * 0.08 * (1.0 - progress), sin(angle) * 0.52)
			7: p = Vector2(0.5 + seed * 0.9, -0.60 - life * 0.35)
			8: p = Vector2(cos(angle) * (0.50 - life * 0.30), sin(angle) * (0.50 - life * 0.30) * 0.65 - life * 0.45)
			9: p = Vector2(cos(angle) * (0.16 + life * 0.5), sin(angle) * (0.16 + life * 0.5) * 0.5 + life * 0.12)
		values.append_array(PackedFloat32Array([p.x, p.y, sin(PI * progress) * sin(PI * life), 0.7 + 0.12 * float(i % 3)]))
	return values
