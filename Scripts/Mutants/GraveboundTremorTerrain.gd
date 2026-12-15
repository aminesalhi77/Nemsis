extends Node2D
## A deterministic set of individual markers and flying stone fragments.
## Coordinates arrive in local ground-axis units from the native sampler.
##
## Canvas-free: each object is one pooled sprite that uses a generated mask
## texture and the stone shader, which takes per-instance tints. Marker edges
## and runes are stretched glow strokes. Every sprite is set or hidden each
## frame, so a skipped or faded object never keeps a stale pose.
const STRIDE := 8
const MARKERS := 12
const OBJECTS := 36
const MASK_SIZE := 64
const GLOW_SIZE := 64
const GLOW_VISIBLE_RATIO := 2.0
const STONE_SHADER: Shader = preload("res://Assets/VFX/Shaders/GraveboundTremorStone.gdshader")
# Marker asymmetry as a fraction of width, chosen by index % 3, as before.
const MARKER_ASYMMETRY := [-0.10, 0.10, 0.0]
const EDGE_STROKES := 3
const RUNE_STROKES := 2
# Half width of the dark fracture line in mask UV units.
const CRACK_HALF := 0.022
const MASK_SAMPLES := 2

var _packet := PackedFloat32Array()
var _unit := 1.0
var _mobile := false
var _built := false
var _stones: Array[Sprite2D] = []
var _edges: Array[Sprite2D] = []
var _runes: Array[Sprite2D] = []
var _marker_textures: Array[Texture2D] = []
var _chip_texture: Texture2D
var _stone_material: ShaderMaterial
var _glow: Texture2D
var _additive: CanvasItemMaterial


func configure(mobile: bool) -> void:
	_mobile = mobile
	z_index = 2


func sample(packet: PackedFloat32Array, unit: float) -> void:
	if packet.size() != OBJECTS * STRIDE or not is_finite(unit) or unit <= 0.0:
		clear()
		return
	_ensure_pool()
	_packet = packet
	_unit = clampf(unit, 0.2, 4.0)
	_apply()


func clear() -> void:
	if _packet.is_empty():
		return
	_packet = PackedFloat32Array()
	_hide_all()


func _ensure_pool() -> void:
	if _built:
		return
	_built = true
	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_stone_material = ShaderMaterial.new()
	_stone_material.shader = STONE_SHADER
	for variant in range(MARKER_ASYMMETRY.size()):
		_marker_textures.append(_make_marker_texture(variant))
	_chip_texture = _make_chip_texture()
	for index in range(OBJECTS):
		var stone := Sprite2D.new()
		stone.material = _stone_material
		stone.visible = false
		add_child(stone)
		_stones.append(stone)
		for stroke in range(EDGE_STROKES):
			_edges.append(_make_stroke(false))
		for stroke in range(RUNE_STROKES):
			_runes.append(_make_stroke(true))


func _make_stroke(additive: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _glow
	if additive:
		sprite.material = _additive
	sprite.visible = false
	add_child(sprite)
	return sprite


func _hide_all() -> void:
	for index in range(OBJECTS):
		_stones[index].visible = false
	for sprite in _edges:
		sprite.visible = false
	for sprite in _runes:
		sprite.visible = false


func _apply() -> void:
	_hide_all()
	for index in range(OBJECTS):
		if _mobile and index >= MARKERS and index % 2 == 1:
			continue
		var i := index * STRIDE
		var opacity := clampf(_packet[i + 5], 0.0, 1.0)
		if opacity <= 0.01:
			continue
		var center := Vector2(_packet[i], _packet[i + 1]) * _unit
		var width := _packet[i + 2] * _unit
		var height := _packet[i + 3] * _unit
		var angle := _packet[i + 4]
		if not is_finite(center.x) or not is_finite(center.y) or not is_finite(width) or not is_finite(height) or not is_finite(angle):
			continue
		if width <= 0.05 or height <= 0.05:
			continue
		var glow := clampf(_packet[i + 6], 0.0, 1.0)
		if int(_packet[i + 7]) == 0:
			_place_marker(index, center, width, height, angle, opacity, glow)
		else:
			_place_chip(index, center, width, height, angle, opacity, glow)


# Rounded, beveled grave stone with an edge highlight and a rune.
func _place_marker(index: int, center: Vector2, width: float, height: float, angle: float, opacity: float, glow: float) -> void:
	var variant := index % MARKER_ASYMMETRY.size()
	var asymmetry_frac: float = MARKER_ASYMMETRY[variant]
	var asymmetry := asymmetry_frac * width
	var stone := _stones[index]
	stone.texture = _marker_textures[variant]
	stone.visible = true
	stone.position = center + Vector2(0.0, -0.5 * height).rotated(angle)
	stone.rotation = angle
	stone.scale = Vector2(width, height) / float(MASK_SIZE)
	_set_stone_tints(stone, Color(0.22, 0.27, 0.22), Color(0.10, 0.15, 0.13), Color(0.07, 0.10, 0.08), opacity * 0.96)
	var stroke_diameter := maxf(0.7, _unit * 1.1) * GLOW_VISIBLE_RATIO
	var edge_colour := Color(0.40, 0.49, 0.35, opacity * 0.74)
	var p1 := Vector2(-width * 0.50, -height * 0.73)
	var p2 := Vector2(-width * 0.31 + asymmetry, -height * 0.94)
	var p3 := Vector2(width * 0.02 + asymmetry, -height)
	var p4 := Vector2(width * 0.34 + asymmetry, -height * 0.92)
	_place_stroke(_edges[index * EDGE_STROKES + 0], center, angle, p1, p2, stroke_diameter, edge_colour)
	_place_stroke(_edges[index * EDGE_STROKES + 1], center, angle, p2, p3, stroke_diameter, edge_colour)
	_place_stroke(_edges[index * EDGE_STROKES + 2], center, angle, p3, p4, stroke_diameter, edge_colour)
	var rune_x := asymmetry * 0.25
	var rune_colour := Color(0.58, 0.91, 0.47, opacity * (0.20 + 0.75 * glow))
	var rune_diameter := maxf(0.7, _unit * 1.15) * GLOW_VISIBLE_RATIO
	_place_stroke(_runes[index * RUNE_STROKES + 0], center, angle, Vector2(rune_x, -height * 0.70), Vector2(rune_x, -height * 0.26), rune_diameter, rune_colour)
	_place_stroke(_runes[index * RUNE_STROKES + 1], center, angle, Vector2(rune_x - width * 0.18, -height * 0.51), Vector2(rune_x + width * 0.18, -height * 0.51), rune_diameter, rune_colour)


# Irregular flying stone chip, tinted toward green with its glow.
func _place_chip(index: int, center: Vector2, width: float, height: float, angle: float, opacity: float, glow: float) -> void:
	var stone := _stones[index]
	stone.texture = _chip_texture
	stone.visible = true
	stone.position = center + Vector2(0.0, -0.46 * height).rotated(angle)
	stone.rotation = angle
	stone.scale = Vector2(width, height * 1.08) / float(MASK_SIZE)
	var tint := Color(0.23, 0.30, 0.23).lerp(Color(0.42, 0.73, 0.33), glow * 0.42)
	_set_stone_tints(stone, tint, tint, tint, opacity * 0.9)


func _set_stone_tints(stone: Sprite2D, face: Color, bevel: Color, crack: Color, alpha: float) -> void:
	stone.set_instance_shader_parameter("face_tint", face)
	stone.set_instance_shader_parameter("bevel_tint", bevel)
	stone.set_instance_shader_parameter("crack_tint", crack)
	stone.set_instance_shader_parameter("opacity", clampf(alpha, 0.0, 1.0))


# A stroke from local point a to local point b, placed in the object's frame.
func _place_stroke(sprite: Sprite2D, center: Vector2, angle: float, a: Vector2, b: Vector2, diameter: float, colour: Color) -> void:
	var start := center + a.rotated(angle)
	var end := center + b.rotated(angle)
	var span := maxf(start.distance_to(end), 0.5)
	sprite.visible = true
	sprite.position = (start + end) * 0.5
	sprite.rotation = (end - start).angle()
	sprite.scale = Vector2(span * 1.1, diameter) / float(GLOW_SIZE)
	sprite.modulate = colour


# Grave stone mask in unit UV space: silhouette, bevelled side, fracture line.
func _make_marker_texture(variant: int) -> Texture2D:
	var a: float = MARKER_ASYMMETRY[variant]
	var silhouette := PackedVector2Array([
		Vector2(0.0, 1.0), Vector2(0.0, 0.27), Vector2(0.19 + a, 0.06), Vector2(0.52 + a, 0.0),
		Vector2(0.84 + a, 0.08), Vector2(1.0, 0.28), Vector2(1.0, 1.0)
	])
	var bevel := PackedVector2Array([
		Vector2(0.84 + a, 0.08), Vector2(1.0, 0.28), Vector2(1.0, 1.0), Vector2(0.81, 1.0), Vector2(0.81, 0.32)
	])
	var crack := PackedVector2Array([Vector2(0.73, 0.13), Vector2(0.63, 0.31), Vector2(0.70, 0.40)])
	return _rasterise_mask(silhouette, bevel, crack)


func _make_chip_texture() -> Texture2D:
	var silhouette := PackedVector2Array([
		Vector2(0.0, 0.926), Vector2(0.26, 0.231), Vector2(0.68, 0.0), Vector2(1.0, 0.694), Vector2(0.72, 1.0)
	])
	return _rasterise_mask(silhouette, PackedVector2Array(), PackedVector2Array())


# Supersampled mask. Red = face, green = bevel, blue = fracture, alpha = coverage.
func _rasterise_mask(silhouette: PackedVector2Array, bevel: PackedVector2Array, crack: PackedVector2Array) -> Texture2D:
	var image := Image.create(MASK_SIZE, MASK_SIZE, false, Image.FORMAT_RGBA8)
	var weight := 1.0 / float(MASK_SAMPLES * MASK_SAMPLES)
	for y in range(MASK_SIZE):
		for x in range(MASK_SIZE):
			var total := Color(0.0, 0.0, 0.0, 0.0)
			for sy in range(MASK_SAMPLES):
				for sx in range(MASK_SAMPLES):
					var p := Vector2(float(x) + (float(sx) + 0.5) / float(MASK_SAMPLES), float(y) + (float(sy) + 0.5) / float(MASK_SAMPLES)) / float(MASK_SIZE)
					if not _inside_even_odd(p, silhouette):
						continue
					var sample_colour := Color(1.0, 0.0, 0.0, 1.0)
					if bevel.size() > 2 and _inside_even_odd(p, bevel):
						sample_colour = Color(0.0, 1.0, 0.0, 1.0)
					if crack.size() > 1 and _distance_to_polyline(p, crack) < CRACK_HALF:
						sample_colour.b = 1.0
					total += sample_colour
			image.set_pixel(x, y, Color(total.r * weight, total.g * weight, total.b * weight, total.a * weight))
	return ImageTexture.create_from_image(image)


func _inside_even_odd(p: Vector2, poly: PackedVector2Array) -> bool:
	var inside := false
	var count := poly.size()
	var j := count - 1
	for i in range(count):
		var pi := poly[i]
		var pj := poly[j]
		if (pi.y > p.y) != (pj.y > p.y) and p.x < (pj.x - pi.x) * (p.y - pi.y) / (pj.y - pi.y) + pi.x:
			inside = not inside
		j = i
	return inside


func _distance_to_polyline(p: Vector2, points: PackedVector2Array) -> float:
	var best := INF
	for i in range(points.size() - 1):
		var a := points[i]
		var ab := points[i + 1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
		best = minf(best, (a + ab * t).distance_to(p))
	return best


# Soft radial glow texture, built once. No draw calls.
func _make_glow_texture() -> Texture2D:
	var image := Image.create(GLOW_SIZE, GLOW_SIZE, false, Image.FORMAT_RGBA8)
	var half := float(GLOW_SIZE) * 0.5
	for y in range(GLOW_SIZE):
		for x in range(GLOW_SIZE):
			var d := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a := clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	return ImageTexture.create_from_image(image)
