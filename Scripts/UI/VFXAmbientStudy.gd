extends Control
## Ambient and transition motion studies. No portals, combat, scene switches,
## rewards, saves or shared grey-ash defeat behavior are modified.
const NativeRequirement = preload("res://Scripts/World/NativeStardustRequirement.gd")
const COUNT := 32
const DETAIL_COUNT := 12
const DURATION := 2.0
const COLORS := [Color("ff9b43"), Color("b6d6ff"), Color("a6e6ff"), Color("f6cc76"), Color("ff5a50"), Color("ff953d"), Color("f6d275"), Color("a1a8b4"), Color("9ad9ff"), Color("c6b2ff")]
var style := 0
var show_reference := true
# Optional continuous mode for live ambient fields; lab playback stays finite.
var loop_animation := false
var _redraw_elapsed: float = 0.0
var force_fallback := false
# Only the real island opts in. The lab can still explicitly compare fallback.
var require_native := false
var _native_failed := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if (require_native or not force_fallback) and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_ambient_motes"):
			_native = candidate
	if require_native and not NativeRequirement.inspect_candidate(_native).get("ok", false):
		_fail_native("Native stardust could not be initialized.")
		return
	queue_redraw()

func _process(delta: float) -> void:
	if _native_failed or not is_visible_in_tree():
		return
	if loop_animation:
		elapsed = fposmod(elapsed + maxf(delta, 0.0), DURATION)
		_redraw_elapsed += maxf(delta, 0.0)
		if _redraw_elapsed >= 1.0 / 30.0:
			_redraw_elapsed = fmod(_redraw_elapsed, 1.0 / 30.0)
			queue_redraw()
	elif elapsed < DURATION:
		elapsed = minf(elapsed + maxf(delta, 0.0), DURATION)
		queue_redraw()

func _draw() -> void:
	var unit := minf(size.x, size.y) / 500.0
	if _native_failed or unit <= 0.0 or elapsed >= DURATION:
		return
	var t := clampf(elapsed / DURATION, 0.0, 1.0)
	var envelope := maxf(0.0, sin(PI * t))
	var center := size * Vector2(0.5, 0.51)
	var extent := minf(size.x * 0.42, size.y * 0.7)
	var tint: Color = COLORS[clampi(style, 0, 9)]
	var motes := PackedFloat32Array()
	if _native:
		var sampled: Variant = _native.call("sample_ambient_motes", t, style, COUNT)
		if sampled is PackedFloat32Array:
			motes = sampled
	if not NativeRequirement.valid_samples(motes, COUNT):
		if require_native:
			_fail_native("Native stardust returned invalid particle data.")
			return
		motes = _fallback(t)
	match style:
		0:
			# Low warm haze and independently rising sparks.
			draw_rect(Rect2(Vector2(0, size.y * 0.75), Vector2(size.x, size.y * 0.25)), Color(0.4, 0.12, 0.02, envelope * 0.08))
		1:
			# Moving fine constellations; no static star picture.
			for i: int in range(4):
				var a := center + Vector2((float(i) - 1.5) * 70.0, sin(t * 2.0 + i) * 12.0) * unit
				var b := a + Vector2(45, -22) * unit
				draw_line(a, b, Color(tint, envelope * 0.16), 1.0 * unit, true)
		2:
			# A neutral silhouette reference, with a rising selection sweep.
			if show_reference:
				var ref := Rect2(center + Vector2(-35, -65) * unit, Vector2(70, 130) * unit)
				draw_rect(ref, Color(0.17, 0.22, 0.29, 0.65))
			draw_arc(center, 90.0 * unit, -PI * 0.5 + t * 2.0, PI * 0.8 + t * 2.0, 48, Color(tint, envelope * 0.65), 2.0 * unit, true)
		3:
			# Node activation is a short expanding ring.
			for i: int in range(2):
				var phase := fposmod(t + float(i) * 0.5, 1.0)
				draw_arc(center, (15.0 + phase * 85.0) * unit, 0.0, TAU, 48, Color(tint, envelope * sin(PI * phase)), 2.5 * unit, true)
		4:
			# Boss warning uses segmented brackets and a restrained pulse.
			var r := (75.0 + 8.0 * sin(t * 9.0)) * unit
			for i: int in range(4):
				var angle := TAU * float(i) / 4.0 + t * 0.4
				draw_arc(center, r, angle, angle + 0.9, 24, Color(tint, envelope * 0.8), 4.0 * unit, true)
		5:
			# Prototype-only fight wipe: moving dark bands, not the game transition.
			var width := size.x * 0.34 * envelope
			draw_rect(Rect2(0, 0, width, size.y), Color(0.3, 0.07, 0.02, envelope * 0.55))
			draw_rect(Rect2(size.x - width, 0, width, size.y), Color(0.3, 0.07, 0.02, envelope * 0.55))
			draw_line(Vector2(width, 0), Vector2(width, size.y), Color(tint, envelope * 0.6), 3.0 * unit, true)
			draw_line(Vector2(size.x - width, 0), Vector2(size.x - width, size.y), Color(tint, envelope * 0.6), 3.0 * unit, true)
		6:
			# Victory accent: upward arcs and small warm glints.
			for side: float in [-1.0, 1.0]:
				var a := center + Vector2(side * 90.0, 55.0) * unit
				var b := center + Vector2(side * 55.0, -25.0 - 20.0 * t) * unit
				draw_line(a, b, Color(tint, envelope * 0.6), 3.0 * unit, true)
		7:
			# Neutral grey transition study; never replaces shared ash defeat.
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.09, 0.11, envelope * 0.25))
			draw_line(center + Vector2(-70, 50) * unit, center + Vector2(70, 50) * unit, Color(tint, envelope * 0.45), 2.0 * unit, true)
		8:
			# Loading accents are cyclic within this finite replay preview.
			var a := t * TAU * 2.0
			draw_arc(center, 55.0 * unit, a, a + PI * 1.2, 40, Color(tint, envelope * 0.8), 3.0 * unit, true)
		9:
			# Arrival focuses inward to an empty center, not a mutant image.
			for i: int in range(3):
				var a := TAU * float(i) / 3.0 + t * 2.0
				draw_arc(center, (95.0 - 45.0 * t) * unit, a, a + 0.9, 24, Color(tint, envelope * 0.75), 3.0 * unit, true)
	var details := PackedFloat32Array()
	if _native and _native.has_method("sample_ambient_details"):
		var sampled: Variant = _native.call("sample_ambient_details", t, style, DETAIL_COUNT)
		if sampled is PackedFloat32Array:
			details = sampled
	if not NativeRequirement.valid_samples(details, DETAIL_COUNT):
		if require_native:
			_fail_native("Native stardust returned invalid detail data.")
			return
		details = _fallback_details(t)
	_draw_details(center, extent, unit, t, tint, details)
	for i: int in range(COUNT):
		var j := 4 * i
		var point := center + Vector2(motes[j], motes[j + 1]) * extent
		var a := motes[j + 2]
		var r := (2.0 + motes[j + 3] * 2.0) * unit
		if style in [1, 3, 6, 9]:
			draw_line(point - Vector2(r, 0), point + Vector2(r, 0), Color(tint, a), 1.5 * unit, true)
			draw_line(point - Vector2(0, r), point + Vector2(0, r), Color(tint, a), 1.5 * unit, true)
		elif style == 5:
			draw_line(point - Vector2(r * 2.0, 0), point + Vector2(r, 0), Color(tint, a), 1.8 * unit, true)
		elif style == 7:
			draw_rect(Rect2(point - Vector2.ONE * r * 0.4, Vector2.ONE * r * 0.8), Color(tint, a * 0.7))
		else:
			draw_circle(point, r * 0.6, Color(tint, a * 0.85))

# Secondary shapes use native motion where available; Godot draws the accents.
func _draw_details(center: Vector2, extent: float, unit: float, t: float, tint: Color, details: PackedFloat32Array) -> void:
	for i: int in range(DETAIL_COUNT):
		var j := i * 4
		var p := center + Vector2(details[j], details[j + 1]) * extent
		var a := details[j + 2] * 0.45
		var r := (2.0 + details[j + 3] * 2.5) * unit
		var c := Color(tint, a)
		match style:
			0: # warm drifting cinders
				draw_line(p + Vector2(0, r), p - Vector2(0, r), c, 1.3 * unit, true)
			1: # subtle rotating stardust glints
				var axis := Vector2.from_angle(t + float(i)) * r
				draw_line(p - axis, p + axis, c, 1.1 * unit, true)
			2: # selection markers orbit the neutral reference
				draw_arc(p, r, t, t + PI, 12, c, 1.2 * unit, true)
			3: # activation glints radiate outward
				var dir := (p - center).normalized()
				draw_line(p - dir * r, p + dir * r, c, 1.3 * unit, true)
			4: # warning bracket ticks, without repeated screen flashes
				var dir := (p - center).normalized()
				draw_line(p, p + dir * r * 1.5, c, 1.6 * unit, true)
			5: # finite fight-wipe study, not the gameplay transition
				var side := 1.0 if i % 2 != 0 else -1.0
				draw_line(p, p + Vector2(side * r * 2.0, 0), c, 1.5 * unit, true)
			6: # upward victory glints
				draw_line(p - Vector2(r, 0), p + Vector2(r, 0), c, 1.2 * unit, true)
				draw_line(p - Vector2(0, r), p + Vector2(0, r), c, 1.2 * unit, true)
			7: # quiet falling fragments; shared ash defeat is untouched
				draw_rect(Rect2(p - Vector2.ONE * r * 0.3, Vector2.ONE * r * 0.6), c)
			8: # loading study: counter-orbiting dashes (finite preview only)
				var tangent := (p - center).normalized().orthogonal()
				draw_line(p - tangent * r, p + tangent * r, c, 1.3 * unit, true)
			9: # arrival glints converge without implying a portal
				var dir := (center - p).normalized()
				draw_line(p - dir * r, p + dir * r, c, 1.3 * unit, true)

func _fallback_details(progress: float) -> PackedFloat32Array:
	var values := PackedFloat32Array()
	for i: int in range(DETAIL_COUNT):
		var seed := float(i) / float(DETAIL_COUNT - 1)
		var life := fposmod(progress * 0.8 + seed * 0.87, 1.0)
		var angle := seed * TAU
		var side := 1.0 if i % 2 != 0 else -1.0
		var p := Vector2.ZERO
		match style:
			0: p = Vector2((seed - 0.5) * 1.7 + sin(progress * 3.0 + float(i)) * 0.06, 0.7 - life * 1.25)
			1: p = Vector2((seed - 0.5) * 1.5 + sin(progress * 1.5 + float(i)) * 0.03, sin(float(i) * 2.399963229728653) * 0.55 + cos(progress * 1.5 + float(i)) * 0.03)
			2: p = Vector2(cos(angle + progress * 1.4) * 0.52, sin(angle + progress * 1.4) * 0.72)
			3: p = Vector2(cos(angle) * (0.14 + 0.65 * life), sin(angle) * (0.14 + 0.65 * life))
			4: p = Vector2(cos(angle + progress * 0.4) * (0.56 + 0.03 * sin(progress * 9.0)), sin(angle + progress * 0.4) * (0.56 + 0.03 * sin(progress * 9.0)))
			5: p = Vector2(side * (0.96 - 0.72 * life), (seed - 0.5) * 1.3)
			6: p = Vector2(side * (0.45 + 0.12 * sin(angle)), 0.55 - 0.95 * life)
			7: p = Vector2((seed - 0.5) * 1.3 + sin(progress * 1.8 + float(i)) * 0.05, -0.45 + life * 0.9)
			8: p = Vector2(cos(angle - progress * 3.0) * 0.38, sin(angle - progress * 3.0) * 0.38)
			9: p = Vector2(cos(angle + progress * 2.0) * (0.8 - 0.55 * life), sin(angle + progress * 2.0) * (0.8 - 0.55 * life) * 0.7)
		values.append_array(PackedFloat32Array([p.x, p.y, sin(PI * progress) * sin(PI * life), 0.7 + 0.12 * float(i % 3)]))
	return values

func _fallback(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	var envelope := sin(PI * t)
	for i: int in range(COUNT):
		var seed := float(i) / float(COUNT - 1)
		var angle := seed * TAU
		var life := fposmod(t * 1.05 + seed * 0.87, 1.0)
		var point := Vector2.ZERO
		match style:
			0:
				point = Vector2((seed - 0.5) * 1.7 + sin(t * 4.0 + i) * 0.06, 0.65 - life * 1.3)
			1:
				point = Vector2((seed - 0.5) * 1.7 + sin(t * 2.0 + i) * 0.04, sin(float(i) * 2.399963229728653) * 0.55 + cos(t * 2.0 + i) * 0.04)
			2:
				var a := angle + t * 2.0
				point = Vector2(cos(a) * 0.48, sin(a) * 0.68)
			3:
				var r := 0.12 + 0.6 * life
				point = Vector2(cos(angle) * r, sin(angle) * r)
			4:
				var r := 0.5 + 0.08 * sin(t * 9.0)
				point = Vector2(cos(angle) * r, sin(angle) * r)
			5:
				var side := 1.0 if i % 2 != 0 else -1.0
				point = Vector2(side * (1.0 - life) * 0.9, (seed - 0.5) * 1.25 + sin(life * PI) * 0.08)
			6:
				point = Vector2((seed - 0.5) * 1.3 + sin(t * 5.0 + i) * 0.05, 0.55 - life * 1.1)
			7:
				point = Vector2((seed - 0.5) * 1.3 + sin(t * 2.0 + i) * 0.04, -0.55 + life * 1.1)
			8:
				var a := angle + t * 4.0
				point = Vector2(cos(a) * 0.46, sin(a) * 0.46)
			_:
				var a := angle + t * 2.0
				var r := 0.85 - life * 0.65
				point = Vector2(cos(a) * r, sin(a) * r * 0.75)
		result.append_array(PackedFloat32Array([point.x, point.y, envelope * sin(PI * life), 0.7 + 0.15 * float(i % 3)]))
	return result

# Never continue with fallback for the live island. Pausing save writes first
# protects the snapshot if an extension fails while the world is loading.
func _fail_native(reason: String) -> void:
	if _native_failed:
		return
	_native_failed = true
	set_process(false)
	var saver: Node = get_node_or_null("/root/SaveManager")
	if saver:
		saver.set("_island_transition_in_progress", true)
	push_error(reason + " " + NativeRequirement.MESSAGE)
	call_deferred("_show_native_failure", reason)

func _show_native_failure(reason: String) -> void:
	OS.alert(reason + "\n\n" + NativeRequirement.MESSAGE, "Native stardust required")
	get_tree().quit(1)
