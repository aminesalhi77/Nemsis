extends Control
## Procedural elemental projectiles; native code samples their paths.
## No gameplay state, sprite sheets, textures or audio.
const COUNT := 22
const WINDUP := 0.22
const TRAVEL := 0.52
const RELEASE := 0.48
var style := 0 # fire, water, lightning, frost, earth, Aether, Umbra, Mecha, Prism, Gravebound
# Gameplay adapter suppresses the preview-only charge/impact and ensures that
# curved trails start/end on the authored socket and target.
var delivery_only := false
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
	var tint: Color = [Color("ff681d"), Color("37c9ef"), Color("ad9aff"), Color("a8f2ff"), Color("bd894f"), Color("cda8ff"), Color("9b4bc9"), Color("ff9544"), Color("63f4e4"), Color("92e1bf")][clampi(style, 0, 9)]
	if elapsed < WINDUP:
		if delivery_only:
			return
		var charge := elapsed / WINDUP
		_draw_charge(start, unit, charge, tint)
		return
	if elapsed < WINDUP + TRAVEL:
		var progress := clampf((elapsed - WINDUP) / TRAVEL, 0.0, 1.0)
		var trail := PackedFloat32Array()
		if _native:
			trail = _native.call("sample_projectile_trail", progress, style, COUNT)
		if trail.size() != COUNT * 4:
			trail = _fallback(progress)
		var positions: Array[Vector2] = []
		for i: int in range(COUNT):
			var j := i * 4
			var x: float = trail[j]
			var height: float = trail[j + 1]
			if delivery_only:
				height -= lerpf(_trail_height(0.0), _trail_height(1.0), clampf(x, 0.0, 1.0))
			positions.append(start.lerp(finish, x) + Vector2(0.0, height * size.y))
		# Different silhouettes and secondary motion per element, not just a tint.
		if style == 2:
			for i: int in range(COUNT - 1):
				var alpha := minf(trail[i * 4 + 2], trail[(i + 1) * 4 + 2])
				draw_line(positions[i], positions[i + 1], Color(tint, alpha * 0.5), 7.0 * unit, true)
				draw_line(positions[i], positions[i + 1], Color(0.92, 0.95, 1.0, alpha), 2.0 * unit, true)
				if i % 5 == 0 and alpha > 0.0:
					var branch := Vector2(-8.0, (-1.0 if i % 2 == 0 else 1.0) * (12.0 + 5.0 * sin(elapsed * 35.0 + i))) * unit
					draw_line(positions[i], positions[i] + branch, Color(tint, alpha * 0.7), 1.5 * unit, true)
		elif style >= 3:
			for i: int in range(COUNT - 1, 0, -1):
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
				elif style == 6:
					var bend := Vector2(0, sin(elapsed * 12.0 + float(i) * 0.8) * r * 1.6)
					draw_line(p + bend, positions[i - 1] - bend * 0.25, Color(0.28, 0.08, 0.38, alpha * 0.7), r * 1.6, true)
					if i % 5 == 0:
						draw_arc(p + bend, r * 1.4, 1.0, 4.0, 14, Color(tint, alpha * 0.7), 1.4 * unit, true)
				elif style == 7:
					var width := (2.0 + float(i % 3) * 1.5) * unit
					draw_line(p, positions[i - 1], Color(1.0, 0.35, 0.06, alpha * 0.8), width * 2.5, true)
					draw_line(p, positions[i - 1], Color(1.0, 0.9, 0.55, alpha), width, true)
				elif style == 9:
					# Offset, curling ribbons peel away from the moving skull.
					var curl := Vector2(0, sin(elapsed * 10.0 - float(i) * 0.55) * (4.0 + float(i) * 0.38)) * unit
					draw_line(p + curl, positions[i - 1] + curl * 0.75, Color(0.24, 0.60, 0.48, alpha * 0.48), r * 1.7, true)
					if i % 4 == 0:
						draw_arc(p - curl, r * 1.3, elapsed * 2.0, elapsed * 2.0 + PI, 16, Color(tint, alpha * 0.65), 1.4 * unit, true)
				elif style == 8 and i % 3 == 0:
					var rotation := elapsed * 3.0 + float(i)
					var axis := Vector2.from_angle(rotation) * r
					var side := axis.orthogonal() * 0.7
					draw_colored_polygon(PackedVector2Array([p + axis, p + side, p - axis, p - side]), Color(0.4, 0.95, 0.9, alpha * 0.75))
			var head := positions[0]
			if style == 3:
				var shard := PackedVector2Array([head + Vector2(24, 0) * unit, head + Vector2(-10, -10) * unit, head + Vector2(-18, 0) * unit, head + Vector2(-10, 10) * unit])
				draw_colored_polygon(shard, Color(0.58, 0.86, 1.0, 0.9))
				draw_line(head + Vector2(-10, -10) * unit, head + Vector2(24, 0) * unit, Color(0.95, 1.0, 1.0, 0.9), 1.6 * unit, true)
			elif style == 4:
				var rock := PackedVector2Array()
				for corner: int in range(7):
					var a := TAU * float(corner) / 7.0 + progress * 4.0
					rock.append(head + Vector2.from_angle(a) * (16.0 + float(corner % 3) * 3.0) * unit)
				draw_colored_polygon(rock, Color(0.45, 0.31, 0.20, 1.0))
				draw_line(head + Vector2(-7, -5) * unit, head + Vector2(6, 4) * unit, Color(0.82, 0.60, 0.34, 0.8), 2.0 * unit, true)
			elif style == 5:
				draw_circle(head, 14.0 * unit, Color(0.7, 0.5, 1.0, 0.3))
				draw_circle(head, 7.0 * unit, Color(0.95, 0.88, 1.0, 0.95))
			elif style == 6:
				draw_circle(head, 15.0 * unit, Color(0.16, 0.035, 0.23, 0.85))
				draw_arc(head, 12.0 * unit, progress * 12.0, progress * 12.0 + PI * 1.5, 24, Color(tint, 0.9), 2.4 * unit, true)
			elif style == 7:
				var bolt := PackedVector2Array([head + Vector2(22, 0) * unit, head + Vector2(3, -9) * unit, head + Vector2(-15, -7) * unit, head + Vector2(-15, 7) * unit, head + Vector2(3, 9) * unit])
				draw_colored_polygon(bolt, Color(1.0, 0.48, 0.1, 0.95))
				draw_line(head + Vector2(-9, 0) * unit, head + Vector2(16, 0) * unit, Color(1.0, 0.94, 0.66, 0.95), 3.0 * unit, true)
			elif style == 9:
				# A floating, animated skull silhouette with hollow sockets and a loose jaw.
				var bob := sin(elapsed * 18.0) * 1.5 * unit
				var skull := head + Vector2(0, bob)
				draw_circle(skull, 22.0 * unit, Color(0.20, 0.65, 0.49, 0.16))
				var bone := PackedVector2Array([skull + Vector2(-16, -8) * unit, skull + Vector2(-9, -15) * unit, skull + Vector2(7, -15) * unit, skull + Vector2(16, -8) * unit, skull + Vector2(15, 4) * unit, skull + Vector2(9, 9) * unit, skull + Vector2(-10, 9) * unit, skull + Vector2(-16, 3) * unit])
				draw_colored_polygon(bone, Color(0.72, 0.91, 0.76, 0.90))
				draw_circle(skull + Vector2(-7, -3) * unit, 3.2 * unit, Color(0.07, 0.24, 0.20, 0.95))
				draw_circle(skull + Vector2(7, -3) * unit, 3.2 * unit, Color(0.07, 0.24, 0.20, 0.95))
				var jaw_y := (10.0 + 2.0 * sin(elapsed * 15.0)) * unit
				draw_line(skull + Vector2(-8.0 * unit, jaw_y), skull + Vector2(8.0 * unit, jaw_y), Color(0.80, 0.97, 0.81, 0.85), 3.0 * unit, true)
				for tooth: int in range(3):
					var tx := float(tooth - 1) * 5.0 * unit
					draw_line(skull + Vector2(tx, jaw_y - 2.0 * unit), skull + Vector2(tx, jaw_y + 2.0 * unit), Color(0.14, 0.39, 0.30, 0.8), unit, true)
			else:
				var crystal := PackedVector2Array([head + Vector2(21, 0) * unit, head + Vector2(0, -13) * unit, head + Vector2(-16, 0) * unit, head + Vector2(0, 13) * unit])
				draw_colored_polygon(crystal, Color(0.35, 0.88, 0.82, 0.9))
				draw_line(head + Vector2(0, -13) * unit, head + Vector2(21, 0) * unit, Color(0.9, 1.0, 1.0, 0.95), 1.5 * unit, true)
				draw_line(head + Vector2(0, 13) * unit, head + Vector2(21, 0) * unit, Color(0.9, 1.0, 1.0, 0.75), 1.5 * unit, true)
		else:
			for i: int in range(COUNT - 1, -1, -1):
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
	if delivery_only:
		return
	# Use the trail endpoint as the impact origin; several trajectories arc off
	# the nominal baseline. This mirrors the bounded sampler, including fallback.
	finish.y += _trail_height(1.0) * size.y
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
		for i: int in range(8):
			var direction := Vector2.from_angle(TAU * float(i) / 8.0 + 0.2)
			var end := finish + direction * radius
			var mid := finish.lerp(end, 0.5) + direction.orthogonal() * sin(float(i) * 15.0 + t * 20.0) * 10.0 * unit
			draw_line(finish, mid, Color(tint, fade), 3.0 * unit, true)
			draw_line(mid, end, Color(0.9, 0.9, 1.0, fade), 1.5 * unit, true)
	elif style == 3:
		for i: int in range(8):
			var direction := Vector2.from_angle(TAU * float(i) / 8.0)
			var tip := finish + direction * radius
			var wing := direction.orthogonal() * radius * 0.10
			draw_colored_polygon(PackedVector2Array([finish, tip + wing, tip, tip - wing]), Color(0.68, 0.9, 1.0, fade * 0.7))
	elif style == 4:
		draw_set_transform(finish, 0.0, Vector2(1.0, 0.30))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.72, 0.49, 0.28, fade), 4.0 * unit, true)
		draw_set_transform(Vector2.ZERO)
		for i: int in range(9):
			var angle := PI + PI * float(i) / 8.0
			var point := finish + Vector2.from_angle(angle) * radius * (0.45 + float(i % 3) * 0.18) + Vector2(0, t * t * 32.0 * unit)
			draw_circle(point, (3.0 + float(i % 3)) * unit, Color(0.5, 0.34, 0.22, fade))
	elif style == 5:
		draw_arc(finish, radius, 0.0, TAU, 48, Color(tint, fade * 0.7), 2.0 * unit, true)
		for i: int in range(6):
			var direction := Vector2.from_angle(TAU * float(i) / 6.0 + t)
			draw_line(finish + direction * radius * 0.35, finish + direction * radius, Color(0.94, 0.85, 1.0, fade), 2.0 * unit, true)
	elif style == 6:
		var shrink := radius * (1.0 - t * 0.75)
		draw_circle(finish, shrink * 0.5, Color(0.11, 0.025, 0.16, fade * 0.6))
		for i: int in range(3):
			var angle := TAU * float(i) / 3.0 - t * 4.0
			draw_arc(finish, shrink, angle, angle + 1.2, 24, Color(tint, fade), 3.0 * unit, true)
	elif style == 7:
		draw_arc(finish, radius * 0.8, 0.0, TAU, 48, Color(1.0, 0.38, 0.08, fade), 4.0 * unit, true)
		for i: int in range(10):
			var dir := Vector2.from_angle(TAU * float(i) / 10.0)
			draw_line(finish + dir * radius * 0.5, finish + dir * radius * (0.8 + 0.2 * float(i % 2)), Color(1.0, 0.75, 0.32, fade), 2.0 * unit, true)
	elif style == 9:
		# Wisps curl upward and thin out after contact.
		for i: int in range(6):
			var angle := TAU * float(i) / 6.0 + t * 2.0
			var p := finish + Vector2.from_angle(angle) * radius * 0.55 + Vector2(0, -35.0 * t * unit)
			draw_arc(p, (4.0 + t * 12.0) * unit, angle, angle + PI * 1.25, 20, Color(tint, fade * 0.65), 2.0 * unit, true)
	else:
		for i: int in range(7):
			var dir := Vector2.from_angle(TAU * float(i) / 7.0 + t * 0.4)
			var p := finish + dir * radius * (0.55 + 0.12 * float(i % 3))
			var side := dir.orthogonal() * radius * 0.07
			draw_colored_polygon(PackedVector2Array([p + dir * radius * 0.14, p + side, p - dir * radius * 0.14, p - side]), Color(0.52, 0.98, 0.91, fade))
	draw_circle(finish, (5.0 + 18.0 * maxf(0.0, 1.0 - t * 9.0)) * unit, Color(1.0, 1.0, 0.9, maxf(0.0, 1.0 - t * 9.0)))

# Casting silhouettes are short-lived, element-specific lab drawings.
func _draw_charge(origin: Vector2, unit: float, charge: float, tint: Color) -> void:
	var a := charge * 0.75
	var r := (28.0 - 12.0 * charge) * unit
	match style:
		0:
			# Rising, deforming tongues converge before launch.
			for i: int in range(5):
				var x := (float(i) - 2.0) * 6.0 * unit * (1.0 - charge * 0.35)
				var h := (8.0 + 10.0 * charge + 3.0 * sin(charge * 12.0 + i)) * unit
				var lean := sin(charge * 9.0 + i * 2.0) * 4.0 * unit
				draw_colored_polygon(PackedVector2Array([origin + Vector2(x - 3.0 * unit, 8.0 * unit), origin + Vector2(x + lean, -h), origin + Vector2(x + 3.0 * unit, 8.0 * unit)]), Color(1.0, 0.3, 0.04, a * 0.65))
		1:
			# Counter-moving water arcs fold into the projectile.
			for side: float in [-1.0, 1.0]:
				var angle := charge * 2.0 * side
				draw_arc(origin, r, angle, angle + PI * 0.75, 24, Color(tint, a), 2.0 * unit, true)
		2:
			# Short forks pull toward the center, no full-screen flash.
			for i: int in range(4):
				var dir := Vector2.from_angle(float(i) * PI * 0.5 + 0.3)
				var outer := origin + dir * r
				var mid := origin + dir * r * 0.55 + dir.orthogonal() * sin(charge * 18.0 + i) * 4.0 * unit
				draw_line(outer, mid, Color(tint, a), 2.0 * unit, true)
				draw_line(mid, origin, Color(0.94, 0.94, 1.0, a), 1.3 * unit, true)
		3:
			# Ice facets assemble around an empty center.
			for i: int in range(4):
				var dir := Vector2.from_angle(float(i) * PI * 0.5 + charge * 0.4)
				var p := origin + dir * r
				var side := dir.orthogonal() * 3.0 * unit
				draw_colored_polygon(PackedVector2Array([p + dir * 7.0 * unit, p + side, p - dir * 7.0 * unit, p - side]), Color(tint, a * 0.7))
		4:
			# Small stones spiral inward before the main boulder forms.
			for i: int in range(5):
				var dir := Vector2.from_angle(float(i) * TAU / 5.0 + charge * 2.0)
				var p := origin + dir * r
				draw_rect(Rect2(p - Vector2.ONE * 2.5 * unit, Vector2.ONE * 5.0 * unit), Color(0.65, 0.46, 0.29, a))
		5:
			# Aether: partial orbit and four-point glint.
			draw_arc(origin, r, charge * 2.0, charge * 2.0 + PI * 1.3, 28, Color(tint, a), 1.7 * unit, true)
			draw_line(origin - Vector2(7, 0) * unit, origin + Vector2(7, 0) * unit, Color(1.0, 0.93, 1.0, a), 1.4 * unit, true)
			draw_line(origin - Vector2(0, 7) * unit, origin + Vector2(0, 7) * unit, Color(1.0, 0.93, 1.0, a), 1.4 * unit, true)
		6:
			# Broken Umbra arcs contract and counter-rotate.
			for i: int in range(3):
				var angle := float(i) * TAU / 3.0 - charge * 2.5
				draw_arc(origin, r, angle, angle + 0.85, 18, Color(tint, a), 2.5 * unit, true)
		7:
			# Mechanical brackets close horizontally like a focusing aperture.
			for side: float in [-1.0, 1.0]:
				var p := origin + Vector2(side * r, 0)
				draw_line(p + Vector2(0, -10) * unit, p + Vector2(0, 10) * unit, Color(tint, a), 2.5 * unit, true)
				draw_line(p, p - Vector2(side * 7.0, 0) * unit, Color(1.0, 0.9, 0.55, a), 1.5 * unit, true)
		8:
			# Prism facets rotate independently as they gather.
			for i: int in range(3):
				var angle := float(i) * TAU / 3.0 + charge * 1.6
				var p := origin + Vector2.from_angle(angle) * r
				var axis := Vector2.from_angle(-charge * 2.0 + i) * 6.0 * unit
				var side := axis.orthogonal() * 0.5
				draw_colored_polygon(PackedVector2Array([p + axis, p + side, p - axis, p - side]), Color(tint, a * 0.8))
		9:
			# Grave wisps drift into a ring; no death/defeat effect is changed.
			for i: int in range(4):
				var angle := float(i) * PI * 0.5 + charge * 1.5
				var p := origin + Vector2.from_angle(angle) * r
				draw_arc(p, (4.0 + 2.0 * charge) * unit, angle, angle + PI * 1.2, 16, Color(tint, a * 0.7), 1.5 * unit, true)

func _fallback(progress: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i: int in range(COUNT):
		var age := float(i) / float(COUNT - 1)
		var u := progress - age * 0.30
		var x := maxf(0.0, u)
		var y := _trail_height(x)
		result.append_array(PackedFloat32Array([x, y, 0.0 if u < 0.0 else (1.0 - age) * (1.0 - age), 1.0 - age * 0.75]))
	return result

# Shared by the fallback trail and the release anchor to avoid an impact jump.
func _trail_height(x: float) -> float:
	match style:
		0: return sin(x * 15.0) * 0.025 + sin(x * 31.0) * 0.009
		1: return sin(x * 13.0) * 0.055
		2: return sin(x * 37.0) * sin(x * 91.0) * 0.032
		3: return sin(x * 18.0) * 0.014
		4: return -sin(x * PI) * 0.050
		5: return sin(x * 10.0) * 0.035
		6: return sin(x * 17.0) * 0.045
		7: return sin(x * 28.0) * 0.006
		8: return sin(x * 12.0) * sin(x * 5.0) * 0.025
		9: return sin(x * 9.0) * 0.035 - sin(x * PI) * 0.025
	return 0.0
