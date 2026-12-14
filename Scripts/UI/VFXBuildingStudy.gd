extends Control
## Building and resource motion; the optional reference shape is lab-only.
## Never modifies world/game state.
const COUNT := 24
const DURATION := 1.6
var style := 0
var show_reference := true
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_building_motes"):
			_native = candidate
	queue_redraw()

func _process(delta: float) -> void:
	if elapsed < DURATION:
		elapsed = minf(elapsed + maxf(delta, 0.0), DURATION)
		queue_redraw()

func _draw() -> void:
	var unit := minf(size.x, size.y) / 500.0
	if unit <= 0.0:
		return
	var center := size * Vector2(0.5, 0.51)
	var radius := 120.0 * unit
	if show_reference:
		# Neutral stand-in so the effect can be judged against a building silhouette.
		var building := PackedVector2Array([center + Vector2(-0.52, 0.58) * radius, center + Vector2(-0.52, -0.25) * radius, center + Vector2(0.0, -0.65) * radius, center + Vector2(0.52, -0.25) * radius, center + Vector2(0.52, 0.58) * radius])
		draw_colored_polygon(building, Color("243142"))
		var outline := building.duplicate()
		outline.append(building[0])
		draw_polyline(outline, Color("52687a"), 2.0 * unit, true)
	if elapsed >= DURATION:
		return
	var t := clampf(elapsed / DURATION, 0.0, 1.0)
	var envelope := maxf(0.0, sin(PI * t))
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_building_motes", t, style, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(t)
	if style == 0:
		# Scanning horizontal construction beam climbs through the frame.
		var y := (0.62 - t * 1.25) * radius
		draw_line(center + Vector2(-0.64 * radius, y), center + Vector2(0.64 * radius, y), Color(0.3, 0.85, 1.0, envelope * 0.65), 3.0 * unit, true)
		for side: float in [-1.0, 1.0]:
			draw_line(center + Vector2(side * 0.64, -0.7) * radius, center + Vector2(side * 0.64, 0.7) * radius, Color(0.28, 0.72, 0.96, envelope * 0.4), 1.5 * unit, true)
	elif style == 1:
		# Two elliptical rings rise and contract around the building.
		for ring: int in range(2):
			var phase := fposmod(t + float(ring) * 0.5, 1.0)
			var a := envelope * sin(PI * phase)
			draw_set_transform(center + Vector2(0.0, (0.6 - phase * 1.2) * radius), 0.0, Vector2(1.0, 0.28))
			draw_arc(Vector2.ZERO, radius * (0.7 - 0.12 * phase), 0.0, TAU, 48, Color(1.0, 0.7, 0.17, a), 3.5 * unit, true)
			draw_set_transform(Vector2.ZERO)
	elif style == 2:
		# Localized repair sparks and a short restoring cross.
		var cross := 16.0 * unit * envelope
		var c := center + Vector2(0.0, -0.12 * radius)
		draw_line(c + Vector2(-cross, 0), c + Vector2(cross, 0), Color(0.65, 1.0, 0.72, envelope), 4.0 * unit, true)
		draw_line(c + Vector2(0, -cross), c + Vector2(0, cross), Color(0.65, 1.0, 0.72, envelope), 4.0 * unit, true)
	elif style == 3:
		# Town signal radiates upward from the roof.
		var origin := center + Vector2(0.0, -0.65 * radius)
		for ring: int in range(3):
			var phase := fposmod(t + float(ring) * 0.33, 1.0)
			draw_arc(origin, radius * (0.12 + phase * 0.5), -PI * 0.85, -PI * 0.15, 28, Color(1.0, 0.75, 0.3, envelope * sin(PI * phase)), 2.0 * unit, true)
	elif style == 4:
		# Mine extraction: a short moving drill stroke and dust flecks.
		var drill := center + Vector2(-0.15 + 0.035 * sin(t * TAU * 3.0), 0.28 + 0.035 * sin(t * TAU * 3.0)) * radius
		draw_line(drill + Vector2(-20, -20) * unit, drill + Vector2(12, 12) * unit, Color(1.0, 0.72, 0.25, envelope), 4.0 * unit, true)
		draw_arc(drill + Vector2(12, 12) * unit, (8.0 + 8.0 * sin(PI * t)) * unit, -PI, 0, 20, Color(0.85, 0.62, 0.3, envelope), 2.0 * unit, true)
	elif style == 5:
		# Vault deposit: paths pull into the center.
		for i: int in range(4):
			var angle := TAU * float(i) / 4.0 + t * 1.2
			var dir := Vector2.from_angle(angle)
			draw_line(center + dir * radius * 0.68, center + dir * radius * (0.68 - 0.5 * t), Color(1.0, 0.77, 0.25, envelope * 0.65), 2.5 * unit, true)
	elif style == 6:
		# Full-vault ring pulses without inventing new resource behavior.
		var pulse := 0.58 + 0.045 * sin(t * 9.0)
		draw_arc(center, radius * pulse, 0.0, TAU, 48, Color(1.0, 0.7, 0.2, envelope * 0.8), 3.0 * unit, true)
	elif style == 7:
		# Habitat activity: offset orbital accents around the silhouette.
		draw_set_transform(center, t * 0.5, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, radius * 0.65, 0.0, PI * 1.5, 48, Color(0.5, 0.95, 0.72, envelope * 0.7), 2.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
	elif style == 8:
		# Ready indicator: a compact rising lozenge, not a fake currency grant.
		var p := center + Vector2(0, (-0.8 - 0.08 * sin(t * TAU)) * radius)
		var r := 12.0 * unit
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p - Vector2(r, 0)]), Color(1.0, 0.85, 0.3, envelope))
	else:
		# Builder dispatch: directional ground chevrons.
		for i: int in range(3):
			var p := center + Vector2(-0.35 + float(i) * 0.22 + 0.35 * t, 0.53) * radius
			draw_line(p + Vector2(-7, -5) * unit, p, Color(0.65, 0.87, 1.0, envelope), 2.0 * unit, true)
			draw_line(p, p + Vector2(-7, 5) * unit, Color(0.65, 0.87, 1.0, envelope), 2.0 * unit, true)
	_draw_activity_detail(center, radius, unit, t, envelope)
	for i: int in range(COUNT):
		var j := 4 * i
		var point := center + Vector2(motes[j], motes[j + 1]) * radius
		var a := motes[j + 2]
		var r := 4.0 * unit * motes[j + 3]
		if style == 0:
			draw_line(point - Vector2(0, r * 2.0), point + Vector2(0, r), Color(0.55, 0.9, 1.0, a), 2.0 * unit, true)
		elif style == 1:
			var diamond := PackedVector2Array([point + Vector2(0, -r * 1.5), point + Vector2(r, 0), point + Vector2(0, r * 1.5), point - Vector2(r, 0)])
			draw_colored_polygon(diamond, Color(1.0, 0.78, 0.3, a))
		elif style == 2:
			var direction := (point - center).normalized()
			draw_line(point - direction * r, point + direction * r * 1.8, Color(0.65, 1.0, 0.7, a), 2.0 * unit, true)
		elif style in [3, 5, 6, 8]:
			draw_circle(point, r * 0.8, Color(1.0, 0.78, 0.3, a * 0.8))
		elif style == 4:
			draw_rect(Rect2(point - Vector2.ONE * r * 0.5, Vector2.ONE * r), Color(0.83, 0.63, 0.34, a))
		elif style == 7:
			draw_arc(point, r, 0.0, TAU, 12, Color(0.65, 1.0, 0.78, a), 1.4 * unit, true)
		else:
			draw_line(point - Vector2(r, 0), point + Vector2(r, 0), Color(0.7, 0.9, 1.0, a), 1.5 * unit, true)

# Supplemental, finite lab-only motion. Does not use or change real building art.
func _draw_activity_detail(center: Vector2, radius: float, unit: float, t: float, envelope: float) -> void:
	match style:
		0:
			# Short sequential scaffold ticks follow the construction scan upward.
			for i: int in range(5):
				var y := 0.52 - float(i) * 0.24
				var reveal := clampf((t - float(i) * 0.15) / 0.12, 0.0, 1.0)
				for side: float in [-1.0, 1.0]:
					var p := center + Vector2(side * 0.64, y) * radius
					draw_line(p, p + Vector2(-side * 9.0 * reveal * unit, 0), Color(0.48, 0.87, 1.0, envelope * 0.6), 1.5 * unit, true)
		1:
			# Rising arrowheads reinforce the upward upgrade motion.
			for side: float in [-1.0, 1.0]:
				var p := center + Vector2(side * 0.75, 0.55 - t * 1.15) * radius
				draw_line(p + Vector2(-5, 5) * unit, p, Color(1.0, 0.82, 0.38, envelope * 0.7), 1.7 * unit, true)
				draw_line(p, p + Vector2(5, 5) * unit, Color(1.0, 0.82, 0.38, envelope * 0.7), 1.7 * unit, true)
		2:
			# Small converging strokes settle around the repairing cross.
			var c := center + Vector2(0, -0.12 * radius)
			for i: int in range(4):
				var dir := Vector2.from_angle(float(i) * PI * 0.5 + PI * 0.25)
				var outer := c + dir * (32.0 - 12.0 * t) * unit
				draw_line(outer, outer - dir * 7.0 * unit, Color(0.68, 1.0, 0.76, envelope * 0.55), 1.5 * unit, true)
		3:
			# A brief beacon rises above the neutral roof with a soft afterglow.
			var pos := center + Vector2(0, (-0.72 - 0.22 * t) * radius)
			draw_line(pos + Vector2(0, 8.0 * unit), pos - Vector2(0, 8.0 * unit), Color(1.0, 0.88, 0.55, envelope * 0.65), 1.5 * unit, true)
			draw_line(pos - Vector2(5.0 * unit, 0), pos + Vector2(5.0 * unit, 0), Color(1.0, 0.88, 0.55, envelope * 0.65), 1.5 * unit, true)
		4:
			# Flecks originate at the moving drill tip and fall under gravity.
			var drill := center + Vector2(-0.15 + 0.035 * sin(t * TAU * 3.0), 0.28 + 0.035 * sin(t * TAU * 3.0)) * radius + Vector2(12, 12) * unit
			for i: int in range(5):
				var life := fposmod(t * 2.0 + float(i) * 0.19, 1.0)
				var p := drill + Vector2((float(i) - 2.0) * life * 7.0, -life * 18.0 + life * life * 25.0) * unit
				draw_circle(p, (1.5 + float(i % 2)) * unit, Color(0.95, 0.68, 0.30, envelope * sin(PI * life) * 0.8))
		5:
			# Two loose arcs tighten toward the vault as particles arrive.
			for side: float in [-1.0, 1.0]:
				var r := radius * (0.78 - 0.32 * t)
				var angle := t * side * 1.2 + (0.0 if side > 0 else PI)
				draw_arc(center, r, angle, angle + 0.65, 18, Color(1.0, 0.82, 0.38, envelope * 0.45), 1.5 * unit, true)
		6:
			# Short rim ticks make the full indicator distinct from deposit.
			for i: int in range(8):
				var dir := Vector2.from_angle(float(i) * TAU / 8.0 + t * 0.3)
				var p := center + dir * radius * (0.63 + 0.03 * sin(t * 9.0))
				draw_line(p, p + dir * 6.0 * unit, Color(1.0, 0.86, 0.42, envelope * 0.7), 1.5 * unit, true)
		7:
			# Habitat orbit carries softly bobbing, hollow activity glints.
			for i: int in range(3):
				var angle := float(i) * TAU / 3.0 + t * 2.0
				var p := center + Vector2(cos(angle) * 0.68, sin(angle) * 0.37 - 0.05 * sin(t * 7.0 + i)) * radius
				draw_arc(p, (3.0 + 1.5 * sin(PI * t)) * unit, 0.0, TAU, 16, Color(0.72, 1.0, 0.82, envelope * 0.65), 1.3 * unit, true)
		8:
			# A restrained top glint keeps the ready marker readable at small scale.
			var p := center + Vector2(0, (-0.8 - 0.08 * sin(t * TAU)) * radius)
			var width := (4.0 + 3.0 * envelope) * unit
			draw_line(p + Vector2(-width, -18.0 * unit), p + Vector2(width, -18.0 * unit), Color(1.0, 0.94, 0.65, envelope * 0.7), 1.4 * unit, true)
			draw_line(p + Vector2(0, -18.0 * unit - width), p + Vector2(0, -18.0 * unit + width), Color(1.0, 0.94, 0.65, envelope * 0.7), 1.4 * unit, true)
		9:
			# Paired fading footprints move toward the dispatch direction.
			for i: int in range(4):
				var life := fposmod(t * 1.2 + float(i) * 0.24, 1.0)
				var p := center + Vector2(-0.40 + life * 1.05, 0.52 + (0.035 if i % 2 == 0 else -0.035)) * radius
				draw_line(p - Vector2(3, 0) * unit, p + Vector2(3, 0) * unit, Color(0.75, 0.94, 1.0, envelope * sin(PI * life) * 0.6), 2.0 * unit, true)

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(COUNT):
		var seed := float(i) / float(COUNT - 1)
		var life := fposmod(t * 1.15 + seed * 0.85, 1.0)
		var point := Vector2.ZERO
		if style == 0:
			point = Vector2((0.58 if i % 2 != 0 else -0.58) + sin(t * 5.0 + float(i)) * 0.04, 0.7 - life * 1.4)
		elif style == 1:
			var angle := seed * 4.0 * PI + t * 4.0
			point = Vector2(cos(angle) * (0.60 - 0.15 * life), 0.7 - life * 1.4 + sin(angle) * 0.12)
		elif style == 2:
			var angle := float(i) * 2.399963229728653
			var reach := 0.1 + life * (0.35 + 0.08 * float(i % 4))
			point = Vector2(cos(angle) * reach, sin(angle) * reach + 0.25 * life * life)
		elif style == 3:
			point = Vector2(sin(seed * TAU + t * 2.0) * 0.18 * life, -0.55 - life * 0.55)
		elif style == 4:
			point = Vector2((seed - 0.5) * 0.75 + sin(t * 7.0 + float(i)) * 0.04, 0.30 - life * 0.8 + 0.25 * life * life)
		elif style == 5:
			var angle := seed * TAU + t * 1.2
			point = Vector2(cos(angle) * 0.75 * (1.0 - life), sin(angle) * 0.55 * (1.0 - life))
		elif style == 6:
			var angle := seed * TAU + t * 1.5
			point = Vector2(cos(angle) * (0.62 + 0.06 * sin(t * 9.0)), sin(angle) * 0.55)
		elif style == 7:
			var angle := seed * TAU + t * 2.6
			point = Vector2(cos(angle) * (0.55 + 0.1 * sin(t * 4.0)), sin(angle) * 0.38 - life * 0.18)
		elif style == 8:
			var angle := seed * TAU + t * 1.5
			point = Vector2(cos(angle) * 0.32 * (0.5 + life), -0.55 - life * 0.35 + sin(angle) * 0.1)
		else:
			point = Vector2(-0.45 + life * 1.2, 0.48 + sin(t * 6.0 + float(i)) * 0.04 - 0.12 * life)
		result.append_array(PackedFloat32Array([point.x, point.y, sin(PI * t) * sin(PI * life), 0.75 + 0.15 * float(i % 3)]))
	return result
