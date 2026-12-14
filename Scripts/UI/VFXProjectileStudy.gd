extends Control
## Lab-only procedural elemental projectiles; native code samples their paths.
## No gameplay state, sprite sheets, textures or audio.
const COUNT := 22
const WINDUP := 0.22
const TRAVEL := 0.52
const RELEASE := 0.48
var style := 0 # fire, water, lightning, frost, earth, Aether
var force_fallback := false
var elapsed := 0.0
var _native: RefCounted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_projectile_trail"):
			_native = candidate
	queue_redraw()

func _process(delta: float) -> void:
	if elapsed < WINDUP + TRAVEL + RELEASE:
		elapsed = minf(elapsed + maxf(delta, 0.0), WINDUP + TRAVEL + RELEASE)
		queue_redraw()

func _draw() -> void:
	var unit := minf(size.x, size.y) / 500.0
	if unit <= 0.0:
		return
	var start := size * Vector2(0.15, 0.53)
	var finish := size * Vector2(0.85, 0.53)
	var tint: Color = [Color("ff681d"), Color("37c9ef"), Color("ad9aff"), Color("a8f2ff"), Color("bd894f"), Color("cda8ff")][clampi(style, 0, 5)]
	if elapsed < WINDUP:
		var charge := elapsed / WINDUP
		draw_arc(start, (24.0 - 12.0 * charge) * unit, 0.0, TAU * charge, 32, Color(tint, charge * 0.75), 2.5 * unit, true)
		return
	if elapsed < WINDUP + TRAVEL:
		var progress := clampf((elapsed - WINDUP) / TRAVEL, 0.0, 1.0)
		var trail := PackedFloat32Array()
		if _native:
			trail = _native.call("sample_projectile_trail", progress, style, COUNT)
		if trail.size() != COUNT * 4:
			trail = _fallback(progress)
		var positions: Array[Vector2] = []
		for i in range(COUNT):
			var j := i * 4
			positions.append(start.lerp(finish, trail[j]) + Vector2(0.0, trail[j + 1] * size.y))
		# Different silhouettes and secondary motion per element, not just a tint.
		if style == 2:
			for i in range(COUNT - 1):
				var alpha := minf(trail[i * 4 + 2], trail[(i + 1) * 4 + 2])
				draw_line(positions[i], positions[i + 1], Color(tint, alpha * 0.5), 7.0 * unit, true)
				draw_line(positions[i], positions[i + 1], Color(0.92, 0.95, 1.0, alpha), 2.0 * unit, true)
				if i % 5 == 0 and alpha > 0.0:
					var branch := Vector2(-8.0, (-1.0 if i % 2 == 0 else 1.0) * (12.0 + 5.0 * sin(elapsed * 35.0 + i))) * unit
					draw_line(positions[i], positions[i] + branch, Color(tint, alpha * 0.7), 1.5 * unit, true)
		elif style >= 3:
			for i in range(COUNT - 1, 0, -1):
				var alpha := trail[i * 4 + 2]
				if alpha <= 0.0:
					continue
				var p := positions[i]
				var r := (3.0 + 5.0 * trail[i * 4 + 3]) * unit
				if style == 3 and i % 3 == 0:
					var shard := PackedVector2Array([p + Vector2(r, 0), p + Vector2(0, -r * 0.5), p - Vector2(r, 0), p + Vector2(0, r * 0.5)])
					draw_colored_polygon(shard, Color(0.65, 0.92, 1.0, alpha * 0.75))
				elif style == 4 and i % 3 == 0:
					var offset := Vector2(0.0, (float(i % 5) - 2.0) * (2.0 + progress * 4.0)) * unit
					draw_circle(p + offset, r * 0.5, Color(0.47, 0.31, 0.19, alpha * 0.65))
				elif style == 5:
					draw_line(p, positions[i - 1], Color(tint, alpha * 0.55), r * 0.8, true)
					if i % 4 == 0:
						draw_line(p + Vector2(-r, 0), p + Vector2(r, 0), Color(1.0, 0.9, 1.0, alpha), 1.3 * unit, true)
						draw_line(p + Vector2(0, -r), p + Vector2(0, r), Color(1.0, 0.9, 1.0, alpha), 1.3 * unit, true)
			var head := positions[0]
			if style == 3:
				var shard := PackedVector2Array([head + Vector2(24, 0) * unit, head + Vector2(-10, -10) * unit, head + Vector2(-18, 0) * unit, head + Vector2(-10, 10) * unit])
				draw_colored_polygon(shard, Color(0.58, 0.86, 1.0, 0.9))
				draw_line(head + Vector2(-10, -10) * unit, head + Vector2(24, 0) * unit, Color(0.95, 1.0, 1.0, 0.9), 1.6 * unit, true)
			elif style == 4:
				var rock := PackedVector2Array()
				for corner in range(7):
					var a := TAU * float(corner) / 7.0 + progress * 4.0
					rock.append(head + Vector2.from_angle(a) * (16.0 + float(corner % 3) * 3.0) * unit)
				draw_colored_polygon(rock, Color(0.45, 0.31, 0.20, 1.0))
				draw_line(head + Vector2(-7, -5) * unit, head + Vector2(6, 4) * unit, Color(0.82, 0.60, 0.34, 0.8), 2.0 * unit, true)
			else:
				draw_circle(head, 14.0 * unit, Color(0.7, 0.5, 1.0, 0.3))
				draw_circle(head, 7.0 * unit, Color(0.95, 0.88, 1.0, 0.95))
		else:
			for i in range(COUNT - 1, -1, -1):
				var alpha := trail[i * 4 + 2]
				var radius := (14.0 if style == 0 else 10.0) * unit * trail[i * 4 + 3]
				if style == 0:
					draw_circle(positions[i] + Vector2(0.0, sin(elapsed * 20.0 + i) * 4.0 * unit), radius, Color(1.0, 0.20 + 0.25 * (1.0 - float(i) / COUNT), 0.01, alpha * 0.36))
				else:
					draw_arc(positions[i], radius, -1.5, 1.5, 14, Color(tint, alpha * 0.8), 3.0 * unit, true)
					if i % 4 == 0:
						draw_circle(positions[i] + Vector2(-3.0, sin(elapsed * 12.0 + i) * 12.0) * unit, 2.5 * unit, Color(0.7, 0.95, 1.0, alpha))
		if style < 3:
			draw_circle(positions[0], 8.0 * unit, Color(1.0, 0.94, 0.75, 0.95) if style == 0 else Color(0.85, 0.98, 1.0, 0.9))
		return
	var t := clampf((elapsed - WINDUP - TRAVEL) / RELEASE, 0.0, 1.0)
	if t >= 1.0:
		return
	var fade := pow(1.0 - t, 1.6)
	var radius := (12.0 + 90.0 * (1.0 - pow(1.0 - t, 3.0))) * unit
	if style == 1:
		draw_arc(finish, radius, -PI, 0.0, 48, Color(tint, fade), 4.0 * unit, true)
		draw_arc(finish, radius * 0.68, 0.0, PI, 36, Color(0.7, 0.95, 1.0, fade * 0.8), 2.0 * unit, true)
	elif style == 0:
		draw_circle(finish, radius * 0.45, Color(1.0, 0.18, 0.01, fade * 0.35))
		draw_arc(finish, radius, 0.0, TAU, 48, Color(tint, fade), 3.0 * unit, true)
	elif style == 2:
		for i in range(8):
			var direction := Vector2.from_angle(TAU * float(i) / 8.0 + 0.2)
			var end := finish + direction * radius
			var mid := finish.lerp(end, 0.5) + direction.orthogonal() * sin(float(i) * 15.0 + t * 20.0) * 10.0 * unit
			draw_line(finish, mid, Color(tint, fade), 3.0 * unit, true)
			draw_line(mid, end, Color(0.9, 0.9, 1.0, fade), 1.5 * unit, true)
	elif style == 3:
		for i in range(8):
			var direction := Vector2.from_angle(TAU * float(i) / 8.0)
			var tip := finish + direction * radius
			var wing := direction.orthogonal() * radius * 0.10
			draw_colored_polygon(PackedVector2Array([finish, tip + wing, tip, tip - wing]), Color(0.68, 0.9, 1.0, fade * 0.7))
	elif style == 4:
		draw_set_transform(finish, 0.0, Vector2(1.0, 0.30))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.72, 0.49, 0.28, fade), 4.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
		for i in range(9):
			var angle := PI + PI * float(i) / 8.0
			var point := finish + Vector2.from_angle(angle) * radius * (0.45 + float(i % 3) * 0.18) + Vector2(0, t * t * 32.0 * unit)
			draw_circle(point, (3.0 + float(i % 3)) * unit, Color(0.5, 0.34, 0.22, fade))
	else:
		draw_arc(finish, radius, 0.0, TAU, 48, Color(tint, fade * 0.7), 2.0 * unit, true)
		for i in range(6):
			var direction := Vector2.from_angle(TAU * float(i) / 6.0 + t)
			draw_line(finish + direction * radius * 0.35, finish + direction * radius, Color(0.94, 0.85, 1.0, fade), 2.0 * unit, true)
	draw_circle(finish, (5.0 + 18.0 * maxf(0.0, 1.0 - t * 9.0)) * unit, Color(1.0, 1.0, 0.9, maxf(0.0, 1.0 - t * 9.0)))

func _fallback(progress: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i in range(COUNT):
		var age := float(i) / float(COUNT - 1)
		var u := progress - age * 0.30
		var x := maxf(0.0, u)
		var y := sin(x * 15.0) * 0.025 + sin(x * 31.0) * 0.009
		if style == 1:
			y = sin(x * 13.0) * 0.055
		elif style == 2:
			y = sin(x * 37.0) * sin(x * 91.0) * 0.032
		elif style == 3:
			y = sin(x * 18.0) * 0.014
		elif style == 4:
			y = -sin(x * PI) * 0.050
		else:
			y = sin(x * 10.0) * 0.035
		result.append_array(PackedFloat32Array([x, y, 0.0 if u < 0.0 else (1.0 - age) * (1.0 - age), 1.0 - age * 0.75]))
	return result
