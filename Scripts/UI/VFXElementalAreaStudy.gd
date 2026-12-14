extends Control
## Ten isolated elemental area/ultimate studies. Native motion, Godot drawing.
## No gameplay, damage, enemy targeting, camera shake or save changes.
const COUNT := 32
const DURATION := 1.45
const COLORS := [Color("ff6925"), Color("4ac8ed"), Color("b0efff"), Color("d0bdff"), Color("b58a57"), Color("dfc5ff"), Color("a258c4"), Color("ffa456"), Color("72ecd9"), Color("8be1b3")]
var style := 0
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_elemental_area"):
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
	var alpha := maxf(0.0, sin(PI * t))
	var center := size * Vector2(0.5, 0.52)
	var radius := 180.0 * unit
	var tint: Color = COLORS[clampi(style, 0, 9)]
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_elemental_area", t, style, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(t)
	# Element-specific silhouettes are recomputed each frame, without still art.
	match style:
		0:
			# A rolling flame front; each tongue changes lean and height.
			var front := center.x + (-0.9 + t * 1.8) * radius
			for i: int in range(10):
				var x := front - float(i) * 10.0 * unit
				var base := center.y + 0.5 * radius
				var h := (30.0 + 24.0 * (0.5 + 0.5 * sin(t * 15.0 + i))) * unit
				var lean := sin(t * 10.0 + i * 2.0) * 9.0 * unit
				draw_colored_polygon(PackedVector2Array([Vector2(x - 11.0 * unit, base), Vector2(x + lean, base - h), Vector2(x + 11.0 * unit, base)]), Color(1.0, 0.25, 0.02, alpha * 0.55))
		1:
			# A crest with a curling tip moves left to right.
			var front := center + Vector2(-0.9 + t * 1.8, 0.4) * radius
			var a := front + Vector2(-80.0, 0) * unit
			var b := front + Vector2(-35.0, -35.0 - 8.0 * sin(t * 12.0)) * unit
			var c := front + Vector2(0, -58.0) * unit
			draw_line(a, b, Color(tint, alpha * 0.6), 12.0 * unit, true)
			draw_line(b, c, Color(0.74, 0.97, 1.0, alpha), 4.0 * unit, true)
			draw_arc(c + Vector2(-8, 10) * unit, 10.0 * unit, -PI, 0.5, 20, Color(0.8, 1.0, 1.0, alpha), 3.0 * unit, true)
		2:
			# Staggered spikes grow up from a common ground line.
			for i: int in range(9):
				var x := (float(i) - 4.0) * 0.18 * radius
				var growth := clampf(t * 2.5 - float(i % 3) * 0.18, 0.0, 1.0)
				var base := center + Vector2(x, 0.50 * radius)
				var h := (0.22 + 0.10 * float(i % 3)) * radius * growth
				draw_colored_polygon(PackedVector2Array([base + Vector2(-10.0 * unit, 0), base + Vector2(0, -h), base + Vector2(10.0 * unit, 0)]), Color(0.65, 0.9, 1.0, alpha * 0.75))
		3:
			# Repeated zigzag bolts strike from above, not a whole-screen flash.
			for i: int in range(4):
				var strike := clampf((t - (0.06 + float(i) * 0.18)) / 0.22, 0.0, 1.0)
				var strike_alpha := sin(PI * strike) * alpha
				var x := (float(i) - 1.5) * 0.38 * radius
				var start := center + Vector2(x, -0.7 * radius)
				var mid := center + Vector2(x + sin(t * 24.0 + i) * 12.0 * unit, -0.1 * radius)
				var end := center + Vector2(x + 8.0 * unit, 0.5 * radius)
				draw_line(start, mid, Color(tint, strike_alpha * 0.75), 3.0 * unit, true)
				draw_line(mid, end, Color(0.95, 0.92, 1.0, strike_alpha), 2.0 * unit, true)
		4:
			# A crack travels across the ground with offset branches.
			var left := center + Vector2(-0.9, 0.48) * radius
			var end := center + Vector2(-0.9 + 1.8 * t, 0.48) * radius
			var mid := left.lerp(end, 0.5) + Vector2(0, -10.0 * unit)
			draw_line(left, mid, Color(tint, alpha), 4.0 * unit, true)
			draw_line(mid, end, Color(0.92, 0.68, 0.35, alpha), 3.0 * unit, true)
			draw_line(mid, mid + Vector2(-8, -18) * unit, Color(tint, alpha), 2.0 * unit, true)
		5:
			# Falling celestial streaks with short circular landing glints.
			for i: int in range(4):
				var x := (float(i) - 1.5) * 0.35 * radius
				var p := fposmod(t * 1.3 + float(i) * 0.23, 1.0)
				var tip := center + Vector2(x + p * 0.18 * radius, (-0.8 + p * 1.4) * radius)
				draw_line(tip - Vector2(12, 48) * unit, tip, Color(tint, alpha * sin(PI * p)), 3.0 * unit, true)
		6:
			# Counter-rotating broken ellipses compress toward a dark center.
			draw_set_transform(center, 0.0, Vector2(1.0, 0.55))
			for i: int in range(3):
				var a := t * (3.0 if i % 2 == 0 else -3.0) + float(i)
				draw_arc(Vector2.ZERO, radius * (0.3 + 0.15 * i), a, a + PI * 0.9, 32, Color(tint, alpha * 0.7), 3.0 * unit, true)
			draw_set_transform(Vector2.ZERO)
			draw_circle(center, radius * 0.18, Color(0.1, 0.02, 0.14, alpha * 0.55))
		7:
			# Mechanical salvo: discrete descending tracers, separately phased.
			for i: int in range(5):
				var x := (float(i) - 2.0) * 0.28 * radius
				var p := fposmod(t * 1.4 + float(i) * 0.19, 1.0)
				var tip := center + Vector2(x, (-0.8 + p * 1.4) * radius)
				draw_line(tip - Vector2(0, 48) * unit, tip, Color(1.0, 0.5, 0.12, alpha * sin(PI * p)), 5.0 * unit, true)
				draw_line(tip - Vector2(0, 38) * unit, tip, Color(1.0, 0.9, 0.6, alpha * sin(PI * p)), 2.0 * unit, true)
		8:
			# A narrow beam sweeps across the target area, with split edges.
			var x := (-0.85 + t * 1.7) * radius
			var a := center + Vector2(x, -0.6 * radius)
			var b := center + Vector2(x + 18.0 * unit, 0.6 * radius)
			draw_line(a, b, Color(tint, alpha * 0.3), 20.0 * unit, true)
			draw_line(a, b, Color(0.85, 1.0, 0.95, alpha), 3.0 * unit, true)
			draw_line(a + Vector2(8, 0) * unit, b + Vector2(8, 0) * unit, Color(0.7, 0.8, 1.0, alpha * 0.65), 1.5 * unit, true)
		9:
			# Spectral hands emerge and curl, rather than using a skull picture.
			for i: int in range(5):
				var base := center + Vector2((float(i) - 2.0) * 0.28, 0.5) * radius
				var h := (0.2 + 0.25 * sin(PI * t)) * radius
				var tip := base + Vector2(sin(t * 6.0 + i) * 8.0 * unit, -h)
				draw_line(base, tip, Color(tint, alpha * 0.6), 4.0 * unit, true)
				for finger: int in range(3):
					var dir := Vector2((float(finger) - 1.0) * 7.0, -10.0) * unit
					draw_line(tip, tip + dir, Color(0.75, 1.0, 0.85, alpha * 0.75), 2.0 * unit, true)
	_draw_follow_through(center, radius, unit, t, alpha, tint)
	for i: int in range(COUNT):
		var j := i * 4
		var p := center + Vector2(motes[j], motes[j + 1]) * radius
		var a := motes[j + 2]
		var r := (2.5 + motes[j + 3] * 3.0) * unit
		if style in [2, 8]:
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.5), p + Vector2(r, 0), p + Vector2(0, r * 1.5), p - Vector2(r, 0)]), Color(tint, a * 0.8))
		elif style in [3, 5, 7]:
			draw_line(p - Vector2(0, r * 2.0), p + Vector2(0, r), Color(tint, a), 1.8 * unit, true)
		elif style == 4:
			draw_rect(Rect2(p - Vector2.ONE * r * 0.5, Vector2.ONE * r), Color(tint, a * 0.8))
		elif style in [1, 9]:
			draw_arc(p, r, 0.0, TAU, 12, Color(tint, a * 0.75), 1.5 * unit, true)
		else:
			draw_circle(p, r * 0.65, Color(tint, a * 0.75))

# Element-specific release details; Godot draws these on top of native motion.
func _draw_follow_through(center: Vector2, radius: float, unit: float, t: float, alpha: float, tint: Color) -> void:
	match style:
		0:
			# Cinders rise behind the rolling front.
			for i: int in range(8):
				var life := fposmod(t * 1.2 + float(i) * 0.17, 1.0)
				var pos := center + Vector2(-0.9 + t * 1.8 - 0.12 - life * (0.3 + float(i % 3) * 0.06), 0.48 - life * (0.5 + float(i % 2) * 0.1)) * radius
				draw_line(pos, pos + Vector2(0, 6.0 * unit), Color(1.0, 0.60, 0.18, alpha * sin(PI * life) * 0.75), 1.6 * unit, true)
		1:
			# Foam curls fall away behind the crest.
			for i: int in range(5):
				var life := fposmod(t * 1.1 + float(i) * 0.21, 1.0)
				var pos := center + Vector2(-0.9 + t * 1.8 - 0.18 - life * 0.38, 0.36 - sin(PI * life) * 0.25 + life * life * 0.1) * radius
				draw_arc(pos, (3.0 + life * 4.0) * unit, PI, TAU, 16, Color(0.8, 1.0, 1.0, alpha * sin(PI * life) * 0.65), 1.5 * unit, true)
		2:
			# Staggered short cracks form under the ice field.
			for i: int in range(5):
				var growth := clampf((t - float(i) * 0.07) * 2.2, 0.0, 1.0)
				var origin := center + Vector2((float(i) - 2.0) * 0.27, 0.5) * radius
				var end := origin + Vector2((12.0 + float(i % 2) * 7.0) * growth, 5.0 * growth) * unit
				draw_line(origin, end, Color(0.85, 0.99, 1.0, alpha * 0.65), 1.5 * unit, true)
		3:
			# Each brief bolt leaves a low expanding contact ring.
			for i: int in range(4):
				var phase := clampf((t - (0.10 + float(i) * 0.18)) / 0.30, 0.0, 1.0)
				if phase > 0.0 and phase < 1.0:
					var pos := center + Vector2((float(i) - 1.5) * 0.38 * radius + 8.0 * unit, 0.5 * radius)
					draw_set_transform(pos, 0.0, Vector2(1.0, 0.25))
					draw_arc(Vector2.ZERO, (4.0 + phase * 27.0) * unit, 0.0, TAU, 24, Color(tint, (1.0 - phase) * alpha * 0.65), 2.0 * unit, true)
					draw_set_transform(Vector2.ZERO)
		4:
			# Rock fragments lift then settle after the fault reaches them.
			for i: int in range(7):
				var phase := clampf((t - float(i) * 0.1) / 0.4, 0.0, 1.0)
				var pos := center + Vector2(-0.75 + float(i) * 0.25, 0.48 - sin(PI * phase) * (0.10 + float(i % 3) * 0.03)) * radius
				var edge := (3.0 + float(i % 3) * 1.5) * unit
				draw_rect(Rect2(pos - Vector2.ONE * edge * 0.5, Vector2.ONE * edge), Color(0.62, 0.43, 0.28, alpha * sin(PI * phase) * 0.8))
		5:
			# Landing glints correspond to the timed falling streaks.
			for i: int in range(4):
				var life := fposmod(t * 1.3 + float(i) * 0.23, 1.0)
				var landing := clampf((life - 0.76) / 0.24, 0.0, 1.0)
				if landing > 0.0:
					var pos := center + Vector2((float(i) - 1.5) * 0.35 + 0.18, 0.6) * radius
					draw_arc(pos, (3.0 + landing * 14.0) * unit, 0.0, TAU, 24, Color(tint, alpha * sin(PI * landing) * 0.75), 1.5 * unit, true)
		6:
			# Dim curved-direction filaments pull toward the core.
			for i: int in range(6):
				var angle := float(i) * TAU / 6.0 + t * 3.0
				var outer := Vector2(cos(angle), sin(angle) * 0.55) * radius * 0.68
				var inner := Vector2(cos(angle - 0.45), sin(angle - 0.45) * 0.55) * radius * 0.25
				draw_line(center + outer, center + inner, Color(tint, alpha * 0.28), 1.5 * unit, true)
		7:
			# Angular blast marks are timed to the tracer endpoints.
			for i: int in range(5):
				var life := fposmod(t * 1.4 + float(i) * 0.19, 1.0)
				var hit := clampf((life - 0.78) / 0.22, 0.0, 1.0)
				if hit > 0.0:
					var pos := center + Vector2((float(i) - 2.0) * 0.28, 0.6) * radius
					var width := (4.0 + hit * 18.0) * unit
					draw_line(pos + Vector2(-width, 0), pos + Vector2(0, -4.0 * unit), Color(tint, alpha * sin(PI * hit) * 0.8), 2.0 * unit, true)
					draw_line(pos + Vector2(0, -4.0 * unit), pos + Vector2(width, 0), Color(tint, alpha * sin(PI * hit) * 0.8), 2.0 * unit, true)
		8:
			# Small glints peel away from the sweeping beam.
			for i: int in range(5):
				var life := fposmod(t * 1.2 + float(i) * 0.23, 1.0)
				var pos := center + Vector2(-0.85 + t * 1.7 - life * 0.24, -0.5 + float(i) * 0.25) * radius
				var width := (3.0 + life * 5.0) * unit
				draw_line(pos - Vector2(width, 0), pos + Vector2(width, 0), Color(0.86, 1.0, 0.98, alpha * sin(PI * life) * 0.7), 1.3 * unit, true)
		9:
			# Wisps rise from the ground around the spectral hands.
			for i: int in range(5):
				var life := fposmod(t * 0.85 + float(i) * 0.19, 1.0)
				var pos := center + Vector2((float(i) - 2.0) * 0.28 + sin(t * 4.0 + i) * 0.04, 0.43 - life * 0.6) * radius
				draw_arc(pos, (3.0 + life * 6.0) * unit, t * 2.0, t * 2.0 + PI * 1.2, 16, Color(tint, alpha * sin(PI * life) * 0.55), 1.5 * unit, true)

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	var envelope := sin(PI * t)
	for i: int in range(COUNT):
		var seed := float(i) / float(COUNT - 1)
		var life := fposmod(t * 1.15 + seed * 0.87, 1.0)
		var angle := seed * TAU
		var p := Vector2.ZERO
		match style:
			0:
				p = Vector2(-0.9 + t * 1.8 - life * 0.3, 0.5 - life * 0.8 + 0.08 * sin(angle * 3.0 + t * 8.0))
			1:
				p = Vector2(-0.9 + t * 1.8 - life * 0.25, 0.4 - sin(life * PI) * 0.45 + sin(angle * 2.0) * 0.08)
			2:
				p = Vector2((seed - 0.5) * 1.7, 0.5 - life * (0.45 + 0.12 * float(i % 3)))
			3:
				p = Vector2((seed - 0.5) * 1.6 + sin(t * 24.0 + i) * 0.03, -0.7 + life * 1.4)
			4:
				p = Vector2((seed - 0.5) * 1.7, 0.45 - sin(PI * life) * (0.25 + float(i % 3) * 0.08))
			5:
				p = Vector2((seed - 0.5) * 1.5 + life * 0.3, -0.85 + life * 1.5)
			6:
				var a := angle + t * 4.0
				var r := 0.2 + 0.7 * (1.0 - life)
				p = Vector2(cos(a) * r, sin(a) * r * 0.55)
			7:
				p = Vector2((seed - 0.5) * 1.4 + life * 0.12, -0.85 + life * 1.55)
			8:
				p = Vector2(-0.85 + t * 1.7 + sin(angle * 2.0) * 0.08, (seed - 0.5) * 1.1)
			_:
				p = Vector2((seed - 0.5) * 1.5 + sin(t * 4.0 + i) * 0.04, 0.5 - life * 0.95)
		result.append_array(PackedFloat32Array([p.x, p.y, envelope * sin(PI * life), 0.7 + 0.15 * float(i % 3)]))
	return result
