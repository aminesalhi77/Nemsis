extends Node2D
class_name RigDefeatDebris
## Presentation-only breakup. Snapshot once, then sample absolute trajectories:
## identical at 30/60/144 FPS, at 2x speed, after a large delta, or while scrubbing.
## No physics bodies, damage, timers, tweens, or detached gameplay nodes.

var fragments: Array[Dictionary] = []
var _chips: Array[Dictionary] = []
var _origin := Vector2.ZERO
var _age: float = 0.0
var _theme: String = "default"
const BOUNCE_SECONDS: float = 0.18

func capture(sources: Dictionary, settings: Dictionary, master_size: Vector2) -> void:
	_theme = str(settings.get("theme", "default"))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(settings.get("seed", 8327))
	var compact: bool = bool(settings.get("pile", false))
	var limit: float = master_size.x * float(settings.get("spread_limit", 0.14))
	for part_name in sources:
		if _theme in ["terra", "mecha", "prism", "grave"] and str(part_name).begins_with("seam_"):
			continue
		var source: Sprite2D = sources[part_name] as Sprite2D
		if source.texture == null:
			continue
		var piece := Sprite2D.new()
		piece.name = "Debris_" + str(part_name)
		piece.texture = source.texture
		if _theme in ["mecha", "prism"] or _theme == "grave":
			piece.material = source.material
		# Rotate about the visible part's center, not its former bone socket.
		var dimensions: Vector2 = source.texture.get_size()
		var start: Transform2D = source.transform
		start.origin = source.transform * (source.offset + dimensions * 0.5)
		piece.transform = start
		add_child(piece)
		for child in source.get_children():
			if child.name == "Eyelids":
				var eyelids: Node2D = child.duplicate() as Node2D
				eyelids.position = (child as Node2D).position - source.offset - dimensions * 0.5
				eyelids.set("eyes", (child.get("eyes") as Array).duplicate(true))
				piece.add_child(eyelids)
				eyelids.call("tick", 0.0, true)
		var sign_x: float = signf(start.origin.x)
		if absf(sign_x) < 0.1:
			sign_x = -1.0 if rng.randf() < 0.5 else 1.0
		var spin: float = rng.randf_range(0.7, 2.4) * sign_x
		if compact:
			spin = rng.randf_range(0.15, 0.65) * sign_x
		var end_angle: float = start.get_rotation() + spin
		var piece_scale: Vector2 = start.get_scale()
		var end_x: float = clampf(start.origin.x + sign_x * rng.randf_range(180, 440), -limit, limit)
		if compact:
			end_x = clampf(start.origin.x * 0.16 + rng.randf_range(-0.025, 0.025) * master_size.x, -limit, limit)
		var end_y: float = -_support_height(dimensions, piece_scale, end_angle)
		fragments.append({
			"sprite": piece, "start": start.origin, "end": Vector2(end_x, end_y),
			"angle": start.get_rotation(), "spin": spin, "scale": piece_scale, "skew": start.get_skew(),
			"size": dimensions, "flight": rng.randf_range(0.52, 0.82),
			"arc": rng.randf_range(0.015, 0.035) * master_size.y if compact else rng.randf_range(220, 480),
			"bounce": rng.randf_range(0.003, 0.009) * master_size.y if compact else rng.randf_range(16, 42)
		})
		if str(part_name) == "torso":
			_origin = start.origin
	# Paint small cheese crumbs, armor chips and short-lived cyan reactor sparks.
	for i in range(28):
		var compact_chips: bool = _theme in ["terra", "prism", "grave"]
		_chips.append({
			"start": _origin + Vector2(rng.randf_range(-100, 100), rng.randf_range(-70, 70)),
			"end": Vector2(rng.randf_range(-master_size.x * (0.2 if compact_chips else 0.3), master_size.x * (0.2 if compact_chips else 0.3)), -rng.randf_range(8, 28)),
			"arc": rng.randf_range(40, 110) if compact_chips else rng.randf_range(300, 640), "flight": rng.randf_range(0.48, 0.88),
			"size": rng.randf_range(5, 13) if compact_chips else rng.randf_range(13, 28), "angle": rng.randf_range(-PI, PI),
			"spin": rng.randf_range(-7, 7), "kind": i % 3
		})
	sample(0)

func sample(age: float) -> void:
	_age = maxf(0, age)
	for fragment in fragments:
		var flight: float = float(fragment["flight"])
		var progress: float = clampf(_age / flight, 0, 1)
		var point: Vector2 = (fragment["start"] as Vector2).lerp(fragment["end"], progress)
		point.y -= float(fragment["arc"]) * 4 * progress * (1 - progress)
		var angle: float = float(fragment["angle"]) + float(fragment["spin"]) * progress
		if _age >= flight:
			var bounce_progress: float = clampf((_age - flight) / BOUNCE_SECONDS, 0, 1)
			var bounce: float = sin(bounce_progress * PI)
			point.y -= float(fragment["bounce"]) * bounce
			angle += 0.07 * bounce
		var skew_angle: float = lerpf(float(fragment["skew"]), 0.0, progress)
		# Preserve the exact release pose, then resolve any pre-existing collapse
		# overlap with the floor continuously (no one-frame snap at detachment).
		var starting_bottom: float = (fragment["start"] as Vector2).y + _support_height(fragment["size"], fragment["scale"], float(fragment["angle"]), float(fragment["skew"]))
		var floor_allowance: float = maxf(0, starting_bottom) * (1 - progress)
		point.y = minf(point.y, -_support_height(fragment["size"], fragment["scale"], angle, skew_angle) + floor_allowance)
		var sprite: Sprite2D = fragment["sprite"] as Sprite2D
		sprite.transform = Transform2D(angle, fragment["scale"], skew_angle, point)
		var settled_color: Color = Color(0.83, 0.79, 0.70, 1) if _theme == "terra" or _theme == "grave" else Color(0.78, 0.79, 0.82, 1)
		sprite.modulate = Color.WHITE.lerp(settled_color, clampf(_age, 0, 1))
	queue_redraw()

func _support_height(dimensions: Vector2, piece_scale: Vector2, angle: float, skew_angle: float = 0.0) -> float:
	var basis := Transform2D(angle, piece_scale, skew_angle, Vector2.ZERO)
	return (absf(basis.x.y) * dimensions.x + absf(basis.y.y) * dimensions.y) * 0.5

func _draw() -> void:
	# A single reactor discharge, never a repeated full-screen flash.
	if _age < 0.16 and _theme not in ["terra", "prism", "grave"]:
		var discharge: float = 1.0 - _age / 0.16
		draw_circle(_origin, lerpf(360, 55, discharge), Color(0.25, 1, 1, discharge * 0.7), false, 12, true)
		draw_circle(_origin, 95 * discharge, Color(0.82, 1, 1, discharge * 0.85))
	if _theme == "grave" and _age < 0.3:
		var spectral_flash: float = 1.0 - _age / .3
		draw_arc(_origin, 40.0 + _age * 130.0, 0.0, TAU, 32, Color(.65, .25, .8, spectral_flash * .5), 3.0, true)
	if _theme == "prism" and _age < 0.35:
		var sparkle: float = 1.0 - _age / .35
		for i in range(3):
			var color := Color.from_hsv(float(i) / 3.0 + .1, .65, 1.0, sparkle * .6)
			draw_arc(_origin, (50.0 + _age * (140.0 + i * 35.0)), 0.0, TAU, 32, color, 3.0, true)
	for chip in _chips:
		var kind: int = int(chip["kind"])
		var life: float = 0.45 if kind == 2 else 1.0
		if _age >= life:
			continue
		var progress: float = clampf(_age / float(chip["flight"]), 0, 1)
		var point: Vector2 = (chip["start"] as Vector2).lerp(chip["end"], progress)
		point.y -= float(chip["arc"]) * 4 * progress * (1 - progress)
		var angle: float = float(chip["angle"]) + float(chip["spin"]) * _age
		var radius: float = float(chip["size"])
		var color: Color = [Color("806849"), Color("aa9069"), Color("66543e")][kind] if _theme in ["terra", "grave"] else [Color("e9ad38"), Color("73929f"), Color("58f2ff")][kind]
		if _theme == "prism":
			color = [Color("ff96d2"), Color("8bebff"), Color("ffd987")][kind]
		color.a = clampf((life - _age) * 4, 0, 1)
		var points := PackedVector2Array()
		for corner in range(3):
			points.append(point + Vector2.from_angle(angle + float(corner) * TAU / 3) * radius)
		draw_colored_polygon(points, color)
