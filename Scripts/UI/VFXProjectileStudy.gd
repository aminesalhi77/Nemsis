extends Control
## Lab-only procedural elemental projectiles; native code samples their paths.
## No gameplay state, sprite sheets, textures or audio.
const COUNT := 22
const WINDUP := 0.22
const TRAVEL := 0.52
const RELEASE := 0.48
var style := 0 # 0 fire, 1 water, 2 lightning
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
	var tint: Color = [Color("ff681d"), Color("37c9ef"), Color("ad9aff")][clampi(style, 0, 2)]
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
	else:
		for i in range(8):
			var direction := Vector2.from_angle(TAU * float(i) / 8.0 + 0.2)
			var end := finish + direction * radius
			var mid := finish.lerp(end, 0.5) + direction.orthogonal() * sin(float(i) * 15.0 + t * 20.0) * 10.0 * unit
			draw_line(finish, mid, Color(tint, fade), 3.0 * unit, true)
			draw_line(mid, end, Color(0.9, 0.9, 1.0, fade), 1.5 * unit, true)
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
		result.append_array(PackedFloat32Array([x, y, 0.0 if u < 0.0 else (1.0 - age) * (1.0 - age), 1.0 - age * 0.75]))
	return result
