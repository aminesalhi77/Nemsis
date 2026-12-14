extends Control
## Lab-only reward motion studies. Native sampling; Godot procedural drawing.
## Does not award gold, DNA or XP and does not write game state.
const RewardDetails = preload("res://Scripts/UI/VFXRewardDetails.gd")
const COUNT := 20
const DURATION := 1.35
var style := 0 # gold, DNA, XP
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_reward_motes"):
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
	var progress := clampf(elapsed / DURATION, 0.0, 1.0)
	var center := size * Vector2(0.46, 0.57)
	var extent := 180.0 * unit
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_reward_motes", progress, style, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(progress)
	var glow := sin(PI * progress)
	if style == 0:
		draw_circle(center, 70.0 * unit * glow, Color(1.0, 0.55, 0.05, glow * 0.08))
	elif style == 1:
		# Connect the independently rising strands; no static DNA image.
		for i: int in range(0, COUNT - 1, 2):
			var j := i * 4
			var a := center + Vector2(motes[j], motes[j + 1]) * extent
			var b := center + Vector2(motes[j + 4], motes[j + 5]) * extent
			var alpha := minf(motes[j + 2], motes[j + 6])
			draw_line(a, b, Color(0.55, 0.95, 0.8, alpha * 0.6), 2.0 * unit, true)
	else:
		for ring: int in range(2):
			var r := (35.0 + float(ring) * 22.0 + progress * 48.0) * unit
			draw_arc(center, r, progress * 2.0 + float(ring), progress * 2.0 + float(ring) + 2.0, 32, Color(0.3, 0.65, 1.0, glow * 0.5), 2.0 * unit, true)
	var detail_tint: Color = [Color("ffc45a"), Color("7df4d0"), Color("8ccfff")][clampi(style, 0, 2)]
	RewardDetails.draw_accents(self, _native, progress, style, center, extent, unit, detail_tint)
	for i: int in range(COUNT):
		var j := i * 4
		var point := center + Vector2(motes[j], motes[j + 1]) * extent
		var alpha := motes[j + 2]
		var r := 7.0 * unit * motes[j + 3]
		if style == 0:
			# Coin glint changes its visible width as it spins.
			var width := maxf(0.14, absf(cos(elapsed * 12.0 + float(i))))
			draw_set_transform(point, 0.0, Vector2(width, 1.0))
			draw_circle(Vector2.ZERO, r, Color(1.0, 0.65, 0.08, alpha))
			draw_arc(Vector2.ZERO, r * 0.7, 0.0, TAU, 16, Color(1.0, 0.9, 0.45, alpha), 1.2 * unit, true)
			draw_set_transform(Vector2.ZERO)
		elif style == 1:
			var tint := Color(0.15, 0.95, 0.75, alpha) if i % 2 == 0 else Color(0.65, 0.5, 1.0, alpha)
			draw_circle(point, r * 0.65, tint)
		else:
			var points := PackedVector2Array()
			for corner: int in range(8):
				var angle := TAU * float(corner) / 8.0 + elapsed * 1.5
				var length := r * (1.5 if corner % 2 == 0 else 0.45)
				points.append(point + Vector2.from_angle(angle) * length)
			draw_colored_polygon(points, Color(0.6, 0.85, 1.0, alpha))

func _fallback(progress: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(COUNT):
		var offset := float(i) / float(COUNT - 1)
		var t := clampf((progress - offset * 0.25) / 0.75, 0.0, 1.0)
		var point := Vector2.ZERO
		if style == 0:
			var angle := float(i) * 2.399963229728653
			var scatter := sin(PI * t) * (0.35 + float(i % 4) * 0.06)
			point = Vector2(cos(angle) * scatter + 0.85 * t * t, sin(angle) * scatter - 0.75 * t * t)
		elif style == 1:
			var strand := -1.0 if i % 2 != 0 else 1.0
			var phase := offset * 4.0 * PI + progress * 4.0
			point = Vector2(strand * 0.27 * sin(phase) * sin(PI * t), 0.65 - 1.30 * offset - 0.32 * t)
		else:
			var angle := float(i) * 2.399963229728653 + progress * 2.5
			var r := (0.12 + 0.55 * sin(PI * t)) * (0.6 + float(i % 3) * 0.2)
			point = Vector2(cos(angle) * r, sin(angle) * r * 0.65 - 0.50 * t)
		result.append_array(PackedFloat32Array([point.x, point.y, sin(PI * t), 0.75 + 0.15 * float(i % 3)]))
	return result
