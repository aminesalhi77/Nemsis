extends Control
## Lab-only level-up, unlock, common/rare/epic and boss victory studies.
## Rarity colors match InventoryScreen; no reward is granted or saved.
const RewardDetails = preload("res://Scripts/UI/VFXRewardDetails.gd")
const COUNT := 20
const DURATION := 1.4
const TINTS := [Color("f3d57f"), Color("83e4ce"), Color("4ca9ff"), Color("ff9e36"), Color("c46cff"), Color("ffbd58"), Color("f3dca0")]
var style := 0
var show_reference := true # The offer-card stand-in is lab-only.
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
	var p := clampf(elapsed / DURATION, 0.0, 1.0)
	var glow := sin(PI * p)
	var center := size * Vector2(0.5, 0.52)
	var radius := 165.0 * unit
	var tint: Color = TINTS[clampi(style, 0, 6)]
	var motes := PackedFloat32Array()
	if _native:
		motes = _native.call("sample_reward_motes", p, style + 3, COUNT)
	if motes.size() != COUNT * 4:
		motes = _fallback(p)
	match style:
		0:
			# Rising level-up arrows and a low expanding ground halo.
			for i: int in range(3):
				var q := center + Vector2((float(i) - 1.0) * 25.0, 45.0 - p * 75.0) * unit
				draw_line(q + Vector2(-10, 4) * unit, q + Vector2(0, -7) * unit, Color(tint, glow), 3.0 * unit, true)
				draw_line(q + Vector2(0, -7) * unit, q + Vector2(10, 4) * unit, Color(tint, glow), 3.0 * unit, true)
			draw_set_transform(center + Vector2(0, 55) * unit, 0.0, Vector2(1.0, 0.3))
			draw_arc(Vector2.ZERO, (25.0 + 70.0 * p) * unit, 0.0, TAU, 48, Color(tint, glow * 0.65), 2.0 * unit, true)
			draw_set_transform(Vector2.ZERO)
		1:
			# A split ring opens to reveal an empty center, not an unlock action.
			var open := p * 0.55
			for side: float in [-1.0, 1.0]:
				var start := -PI * 0.5 + (0.0 if side > 0 else PI) + side * open
				draw_arc(center, radius * 0.38, start, start + PI * 0.8, 40, Color(tint, glow), 3.0 * unit, true)
		2:
			# Common: compact blue pulse and small circular accents.
			draw_arc(center, radius * (0.18 + 0.22 * p), 0.0, TAU, 48, Color(tint, glow * 0.85), 2.5 * unit, true)
		3:
			# Rare: orange starburst has a different silhouette and travel.
			for i: int in range(8):
				var direction := Vector2.from_angle(TAU * float(i) / 8.0 + 0.1)
				draw_line(center + direction * radius * 0.18, center + direction * radius * (0.25 + 0.35 * p), Color(tint, glow), 3.0 * unit, true)
		4:
			# Epic: counter-rotating elliptical ribbons rather than a recolor.
			for side: float in [-1.0, 1.0]:
				draw_set_transform(center, side * p * 2.0, Vector2(1.0, 0.5))
				draw_arc(Vector2.ZERO, radius * 0.45, 0.0, PI * 1.4, 48, Color(tint, glow * 0.8), 3.0 * unit, true)
				draw_set_transform(Vector2.ZERO)
		5:
			# Boss victory: laurels and falling fragments; no game outcome change.
			for side: float in [-1.0, 1.0]:
				for i: int in range(5):
					var a := PI * 0.55 + float(i) * PI * 0.1
					var q := center + Vector2(side * cos(a) * radius * 0.42, sin(a) * radius * 0.42)
					draw_line(q, q + Vector2(side * 9.0, -11.0) * unit, Color(tint, glow), 3.0 * unit, true)
		6:
			# A neutral offer card unfolds; decorative only, never a live shop offer.
			var open := clampf(p / 0.32, 0.0, 1.0)
			var fade := minf(1.0, (1.0 - p) * 4.0)
			var half_width := (4.0 + 56.0 * (1.0 - pow(1.0 - open, 3.0))) * unit
			var rect := Rect2(center - Vector2(half_width, 75.0 * unit), Vector2(half_width * 2.0, 150.0 * unit))
			if show_reference:
				draw_rect(rect, Color(0.12, 0.16, 0.23, fade * 0.8), true)
				draw_rect(rect, Color(tint, fade * 0.8), false, 2.0 * unit, true)
				if open > 0.7:
					var line_alpha := fade * (open - 0.7) / 0.3
					draw_line(center + Vector2(-30, 26) * unit, center + Vector2(30, 26) * unit, Color(tint, line_alpha * 0.7), 2.0 * unit, true)
					draw_arc(center + Vector2(0, -16) * unit, 18.0 * unit, -PI * 0.5, -PI * 0.5 + TAU * clampf((p - 0.2) / 0.35, 0.0, 1.0), 32, Color(tint, line_alpha), 2.0 * unit, true)
	RewardDetails.draw_accents(self, _native, p, style + 3, center, radius, unit, tint)
	for i: int in range(COUNT):
		var j := i * 4
		var point := center + Vector2(motes[j], motes[j + 1]) * radius
		var alpha := motes[j + 2]
		var r := 4.0 * unit * motes[j + 3]
		if style in [1, 4]:
			var diamond := PackedVector2Array([point + Vector2(0, -r * 1.5), point + Vector2(r, 0), point + Vector2(0, r * 1.5), point - Vector2(r, 0)])
			draw_colored_polygon(diamond, Color(tint, alpha))
		elif style == 5:
			var c := Color(tint, alpha * 0.85)
			draw_line(point - Vector2(r, r), point + Vector2(r, r), c, 2.0 * unit, true)
		else:
			draw_line(point - Vector2(r, 0), point + Vector2(r, 0), Color(tint, alpha), 1.5 * unit, true)
			draw_line(point - Vector2(0, r), point + Vector2(0, r), Color(tint, alpha), 1.5 * unit, true)

func _fallback(progress: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(COUNT):
		var offset := float(i) / float(COUNT - 1)
		var t := clampf((progress - offset * 0.25) / 0.75, 0.0, 1.0)
		var point := Vector2.ZERO
		match style:
			0:
				point = Vector2((offset - 0.5) * 0.9 + sin(float(i) * 2.0 + t * 4.0) * 0.04, 0.65 - t * 1.3)
			1:
				var a := offset * TAU
				point = Vector2(cos(a) * (0.12 + 0.65 * t), sin(a) * (0.12 + 0.65 * t) * 0.8)
			2:
				var a := offset * TAU + progress * 1.4
				point = Vector2(cos(a) * (0.18 + 0.36 * t), sin(a) * (0.18 + 0.36 * t) * 0.8)
			3:
				var a := offset * TAU
				point = Vector2(cos(a) * (0.14 + 0.72 * t), sin(a) * (0.14 + 0.72 * t) * 0.65 - 0.15 * t)
			4:
				var a := offset * 4.0 * PI + progress * 4.0
				point = Vector2(cos(a) * (0.58 - 0.22 * t), 0.55 - 1.1 * t + sin(a) * 0.12)
			6:
				var side := 1.0 if i % 2 != 0 else -1.0
				point = Vector2(side * (0.20 + 0.55 * t) + sin(progress * 5.0 + float(i)) * 0.035, (offset - 0.5) * 0.95 - 0.20 * t)
			_:
				var a := float(i) * 2.399963229728653
				var r := 0.2 + 0.65 * sin(PI * t)
				point = Vector2(cos(a) * r, sin(a) * r * 0.65 + 0.38 * t * t)
		result.append_array(PackedFloat32Array([point.x, point.y, sin(PI * t), 0.75 + 0.15 * float(i % 3)]))
	return result
