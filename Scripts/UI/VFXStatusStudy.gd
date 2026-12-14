extends Control
## Lab-only studies: healing, forming shield, shattering shield. No game state.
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
	else:
		# The shield flashes, then angular fragments fly outward and fall.
		var flash := maxf(0.0, 1.0 - t * 8.0)
		draw_arc(center, radius * (0.55 + t * 0.35), 0.0, TAU, 40, Color(0.7, 0.95, 1.0, flash), 5.0 * unit, true)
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
		else:
			var rotation := TAU * float(i) / COUNT + t * (4.0 + float(i % 3))
			var axis := Vector2.from_angle(rotation) * r
			var side := axis.orthogonal() * 0.55
			var shard := PackedVector2Array([point + axis * 1.5, point + side, point - axis, point - side])
			draw_colored_polygon(shard, Color(0.42, 0.8, 1.0, a * 0.8))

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
		else:
			var r := 0.55 + 0.85 * (1.0 - (1.0 - t) * (1.0 - t))
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.75 + 0.32 * t * t)
		result.append_array(PackedFloat32Array([point.x, point.y, maxf(0.0, sin(PI * t)), 0.7 + float(i % 3) * 0.2]))
	return result
