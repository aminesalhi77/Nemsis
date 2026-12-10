extends Node2D
class_name AttackVFX
## Authored, deterministic vector VFX driven by the SAME animation clock.
## No timers/particles/RNG or gameplay state. Scrubbing and speed changes work.
var actor: CombatSpriteAnimator
var target_world := Vector2.ZERO
var home_world := Vector2.ZERO
var spec: Dictionary = {}
var motion_key: String = ""
var time: float = 0.0
var effects_enabled: bool = true
var sample_count: int = 0

func setup(source: CombatSpriteAnimator, target: Vector2, home: Vector2, motion: String) -> void:
	actor = source
	target_world = target
	home_world = home
	motion_key = motion
	spec = actor.rig.motions[motion]
	z_index = 8
	sample(0)

func sample(seconds: float) -> void:
	time = maxf(0, seconds)
	sample_count += 1
	visible = effects_enabled and is_instance_valid(actor) and actor.rig != null and actor.rig.state == motion_key
	queue_redraw()

func _socket(seconds: float, point: Vector2) -> Vector2:
	var local: Vector2 = actor.rig.socket_at(motion_key, seconds, str(spec["socket"]), point)
	return to_local(actor.rig.to_global(local))

func _color() -> Color:
	match str(spec.get("gene", "")):
		"Prism": return Color("d894ff")
		"Umbra": return Color("a459ff")
		"Aether": return Color("95eeff")
		"Mecha": return Color("53eaff")
		_: return Color("e9b26a")

func _draw() -> void:
	if not effects_enabled or not is_instance_valid(actor) or spec.is_empty():
		return
	var fps: float = float(spec["fps"])
	var frame: float = time * fps
	var release: float = float(spec["release"]) / fps
	var contact: float = float(spec["impact"]) / fps
	var height: float = actor.get_world_visual_height()
	var unit: float = height / 124.0
	var tint: Color = _color()
	var tip := Vector2(float(spec["tip"][0]), float(spec["tip"][1]))
	var muzzle: Vector2 = _socket(time, tip)
	var target: Vector2 = to_local(target_world)
	var delivery: String = str(spec["delivery"])
	# Charge builds at the physical mouth/fist/weapon, never at a screen constant.
	if time < release and frame > 3:
		var charge: float = smoothstep(3, float(spec["release"]), frame)
		_aura(muzzle, (4 + 13 * charge) * unit, tint, charge * 0.65)
		for i in range(8):
			var angle: float = float(i) * TAU / 8 + time * 3
			var radius: float = (27 - 13 * charge) * unit
			draw_line(muzzle + Vector2.from_angle(angle) * radius, muzzle + Vector2.from_angle(angle) * (radius + 4 * unit), Color(tint, charge * 0.7), maxf(1, unit))
	if spec.has("equipment") or str(spec.get("gene")) == "Mecha":
		_swing_trail(frame, unit, tint, tip)
	if delivery == "ranged" and time >= release:
		var until: float = float(spec.get("sustain_end", spec["impact"])) / fps
		var fade: float = clampf((until + 0.15 - time) / 0.15, 0, 1)
		var reach: float = clampf((time - release) / maxf(0.01, contact - release), 0, 1)
		if fade > 0:
			_flame(muzzle, muzzle.lerp(target, reach), unit, tint, fade)
	if delivery == "ground_wave" and time >= release:
		_faultline(to_local(home_world), target, release, contact, unit, tint)
	if delivery == "leap":
		var takeoff: float = float(spec["travel_start"]) / fps
		if time >= takeoff and time < contact:
			var feet: Vector2 = to_local(actor.global_position)
			for i in range(6):
				var x: float = (float(i) - 2.5) * 8 * unit
				draw_line(feet + Vector2(x, 8 * unit), feet + Vector2(x * 1.5, (30 + 8 * sin(time * 13 + i)) * unit), Color(tint, 0.45), 2 * unit, true)
			_ring(to_local(home_world), (time - takeoff) * 95 * unit, tint, clampf(1 - (time - takeoff) * 3, 0, 1), unit)
	if time >= contact:
		var age: float = time - contact
		var sustain: bool = delivery == "ranged" and frame < float(spec.get("sustain_end", 0))
		var life: float = 0.45 if not sustain else 0.8
		var opacity: float = clampf(1 - age / life, 0, 1)
		if opacity > 0:
			_impact(target, age, unit, tint, opacity, delivery in ["ground_wave", "leap"])

func _swing_trail(frame: float, unit: float, tint: Color, tip: Vector2) -> void:
	var start: float = float(spec.get("trail_start", spec["release"]))
	var end: float = float(spec.get("trail_end", spec["impact"]))
	if frame < start or frame > end + 4:
		return
	var fps: float = float(spec["fps"])
	var now: float = minf(frame, end) / fps
	var begin: float = maxf(start / fps, now - 0.15)
	if now - begin < 0.0001:
		return
	var fade: float = 1.0 - clampf((frame - end) / 4, 0, 1)
	var previous_tip: Vector2 = _socket(begin, tip)
	var previous_inner: Vector2 = _socket(begin, tip * 0.28)
	for i in range(1, 13):
		var u: float = float(i) / 12
		var at: float = lerpf(begin, now, u)
		var outer: Vector2 = _socket(at, tip)
		var inner: Vector2 = _socket(at, tip * 0.28)
		var polygon := PackedVector2Array([previous_inner, previous_tip, outer, inner])
		# Two triangles remain valid even when a very short ribbon folds.
		if absf((polygon[1] - polygon[0]).cross(polygon[2] - polygon[0])) > 0.001:
			draw_colored_polygon(PackedVector2Array([polygon[0], polygon[1], polygon[2]]), Color(tint, fade * u * 0.4))
		if absf((polygon[2] - polygon[0]).cross(polygon[3] - polygon[0])) > 0.001:
			draw_colored_polygon(PackedVector2Array([polygon[0], polygon[2], polygon[3]]), Color(tint, fade * u * 0.4))
		draw_line(previous_tip, outer, Color(0.96, 0.95, 1, fade * u * 0.9), maxf(1, 2.5 * unit), true)
		previous_tip = outer
		previous_inner = inner

func _flame(start: Vector2, end: Vector2, unit: float, tint: Color, opacity: float) -> void:
	var difference: Vector2 = end - start
	if difference.length() < 1:
		return
	var normal: Vector2 = difference.normalized().orthogonal()
	for layer in range(3):
		var polygon := PackedVector2Array()
		var width: float = [17.0, 11.0, 4.0][layer] * unit
		for side in [-1.0, 1.0]:
			for j in range(25):
				var i: int = j if side < 0 else 24 - j
				var u: float = float(i) / 24
				var ripple: float = sin(u * 39 - time * 42) * 0.2 + sin(u * 73 + time * 30) * 0.12
				var thickness: float = width * (0.2 + u * 0.8) * (1.0 + ripple)
				polygon.append(start.lerp(end, u) + normal * thickness * side)
		var color: Color = [Color("32134f"), tint, Color("f5d6ff")][layer]
		draw_colored_polygon(polygon, Color(color, opacity * (0.8 if layer != 2 else 0.9)))
	for i in range(20):
		var u: float = fposmod(time * 2.5 + float(i) * 0.173, 1)
		var point: Vector2 = start.lerp(end, u) + normal * sin(float(i) * 7.7 + time * 9) * u * 24 * unit
		draw_circle(point, (1 + u * 2) * unit, Color(tint.lightened(0.4), opacity * u))

func _faultline(start: Vector2, target: Vector2, release: float, contact: float, unit: float, tint: Color) -> void:
	var previous: Vector2 = start
	for i in range(1, 13):
		var u: float = float(i) / 12
		var arrival: float = lerpf(release, contact, u)
		var age: float = time - arrival
		if age < 0 or age > 0.7:
			continue
		var point: Vector2 = start.lerp(target, u) + Vector2(0, sin(float(i) * 4.3) * 3 * unit)
		var fade: float = 1 - age / 0.7
		draw_line(previous, point, Color("30242c"), 7 * unit * fade, true)
		draw_line(previous, point, Color(tint, fade), 2 * unit, true)
		var rise: float = sin(clampf(age / 0.4, 0, 1) * PI)
		var shard := PackedVector2Array([point + Vector2(-8, 0) * unit, point + Vector2(-2, -10 - 22 * rise) * unit, point + Vector2(9, -4) * unit])
		draw_colored_polygon(shard, Color(tint.darkened(0.38), fade))
		draw_line(shard[0], shard[1], Color(tint.lightened(0.3), fade), unit, true)
		previous = point

func _impact(point: Vector2, age: float, unit: float, tint: Color, opacity: float, grounded: bool) -> void:
	var radius: float = (9 + age * 120) * unit
	_aura(point, (15 + age * 35) * unit, tint, opacity * 0.35)
	if grounded:
		_ring(point, radius * 1.3, tint, opacity, unit)
	else:
		draw_arc(point, radius, 0, TAU, 40, Color(tint, opacity * 0.75), maxf(1, 3 * unit * opacity), true)
	for i in range(14):
		var angle: float = float(i) * TAU / 14 + 0.3 * sin(i * 3.7)
		var direction: Vector2 = Vector2.from_angle(angle)
		if grounded:
			direction.y = -absf(direction.y)
		var spread: float = (16 + age * (55 + fposmod(i * 27.3, 90))) * unit
		var debris: Vector2 = point + direction * spread + Vector2(0, age * age * 180 * unit)
		var size: float = (2 + fposmod(i * 1.7, 4)) * unit * opacity
		var triangle := PackedVector2Array([debris + Vector2(-size, size), debris + Vector2(size * 0.3, -size * 2), debris + Vector2(size, size * 0.5)])
		draw_colored_polygon(triangle, Color(tint.lightened(0.25 if i % 2 == 0 else -0.3), opacity))
		if age < 0.15:
			draw_line(point + direction * radius * 0.5, point + direction * radius * 1.8, Color(1, 0.95, 1, opacity), 2 * unit, true)

func _aura(point: Vector2, radius: float, color: Color, alpha: float) -> void:
	for i in range(4, 0, -1):
		draw_circle(point, radius * (1 + float(i) * 0.3), Color(color, alpha * 0.055))
	draw_circle(point, radius * 0.35, Color(color.lightened(0.6), alpha * 0.85))

func _ring(point: Vector2, radius: float, tint: Color, alpha: float, unit: float) -> void:
	if alpha <= 0 or radius <= 0:
		return
	var points := PackedVector2Array()
	for i in range(49):
		points.append(point + Vector2(cos(float(i) * TAU / 48), sin(float(i) * TAU / 48) * 0.26) * radius)
	draw_polyline(points, Color(tint, alpha * 0.7), maxf(1, 2 * unit), true)
