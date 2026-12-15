extends Node2D
## Faceted shard fragments sampled by the attack-specific native kernel.
## The parent aligns the x axis from the attacker to the target and mirrors y
## for left-facing strikes. Coordinates are in unscaled visual-height units.
##
## Canvas-free: every shard is one pooled Sprite2D that uses a generated mask
## texture (red = left lit plane, green = right lit plane, blue = dark base) and
## the shard shader, which takes per-instance tints. Every glint is a pooled
## additive glow sprite stretched along the shard's ridge. The sprites are set
## or hidden each frame, so a skipped or faded shard never keeps a stale pose.
## The outline comes from three baked shard silhouettes chosen by index; the
## packet's per-shard shoulder offsets (indices 8 to 12) no longer change it.
const STRIDE := 14
const MAX_FRAGMENTS := 46
const SHARD_SIZE := 64
const GLOW_SIZE := 64
const SHARD_SHADER: Shader = preload("res://Assets/VFX/Shaders/SovereignFaultbreakerShard.gdshader")
const VARIANT_TIP_U := [0.40, 0.50, 0.60]
const SHARD_BASE_V := 0.72
# Local box of each shard: x spans the width, y runs from -height (tip) to
# +0.06 * height (base). Its centre sits at y = -0.47 * height.
const BOX_BOTTOM := 0.06
const BOX_CENTRE_Y := -0.47
const LEFT_SHOULDER_V := 0.47
const LEFT_SHOULDER_U := 0.0
const RIGHT_SHOULDER_U := 1.0
const BASE_U := 0.56

var _packet := PackedFloat32Array()
var _unit := 1.0
var _mobile := false
var _built := false
var _shards: Array[Sprite2D] = []
var _glints: Array[Sprite2D] = []
var _shard_textures: Array[Texture2D] = []
var _shard_material: ShaderMaterial
var _glow: Texture2D
var _additive: CanvasItemMaterial


func configure(mobile: bool) -> void:
	_mobile = mobile
	z_index = 2


func sample(packet: PackedFloat32Array, unit: float) -> void:
	if not is_finite(unit) or unit <= 0.0 or packet.size() != MAX_FRAGMENTS * STRIDE:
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
	for sprite in _shards:
		sprite.visible = false
	for sprite in _glints:
		sprite.visible = false


func _ensure_pool() -> void:
	if _built:
		return
	_built = true
	_glow = _make_glow_texture()
	for variant in range(VARIANT_TIP_U.size()):
		_shard_textures.append(_make_shard_texture(variant))
	_shard_material = ShaderMaterial.new()
	_shard_material.shader = SHARD_SHADER
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in range(MAX_FRAGMENTS):
		var shard := Sprite2D.new()
		shard.material = _shard_material
		shard.visible = false
		add_child(shard)
		_shards.append(shard)
	for i in range(MAX_FRAGMENTS):
		var glint := Sprite2D.new()
		glint.texture = _glow
		glint.material = _additive
		glint.visible = false
		add_child(glint)
		_glints.append(glint)


func _apply() -> void:
	for index in range(MAX_FRAGMENTS):
		var shard := _shards[index]
		var glint := _glints[index]
		shard.visible = false
		glint.visible = false
		# Preserve the leading wave on lower detail; thin only secondary shards.
		if _mobile and index >= 18 and index % 2 == 1:
			continue
		var offset := index * STRIDE
		var opacity := clampf(_packet[offset + 5], 0.0, 1.0)
		if opacity <= 0.01:
			continue
		var center := Vector2(_packet[offset], _packet[offset + 1]) * _unit
		var width := _packet[offset + 2] * _unit
		var height := _packet[offset + 3] * _unit
		var angle := _packet[offset + 4]
		var heat := clampf(_packet[offset + 6], 0.0, 1.0)
		var kind := int(_packet[offset + 7])
		var lit := clampf(_packet[offset + 13], 0.0, 1.5)
		if not is_finite(center.x) or not is_finite(center.y) or not is_finite(width) or not is_finite(height) or not is_finite(angle):
			continue
		if width <= 0.05 or height <= 0.05:
			continue
		_place_shard(index, center, width, height, angle, opacity, heat, kind, lit)


func _place_shard(index: int, center: Vector2, width: float, height: float, angle: float, opacity: float, heat: float, kind: int, lit: float) -> void:
	var variant := index % VARIANT_TIP_U.size()
	var shard := _shards[index]
	shard.texture = _shard_textures[variant]
	shard.visible = true
	shard.position = center + Vector2(0.0, BOX_CENTRE_Y * height).rotated(angle)
	shard.rotation = angle
	shard.scale = Vector2(width, height * (1.0 + BOX_BOTTOM)) / float(SHARD_SIZE)
	var face_a := Color(0.31, 0.24, 0.21).lerp(Color(0.87, 0.35, 0.10), heat * 0.58)
	var face_b_cool := Color(0.58, 0.40, 0.28) if kind == 2 else Color(0.48, 0.34, 0.25)
	var face_b := face_b_cool.lerp(Color(1.00, 0.63, 0.25), heat * 0.67)
	face_b = Color(face_b.r * lit, face_b.g * lit, face_b.b * lit)
	shard.set_instance_shader_parameter("face_a_tint", face_a)
	shard.set_instance_shader_parameter("face_b_tint", face_b)
	shard.set_instance_shader_parameter("base_tint", Color(0.13, 0.09, 0.08))
	shard.set_instance_shader_parameter("opacity", clampf(opacity * 0.92, 0.0, 1.0))
	if heat <= 0.05:
		return
	# Glint along the tip-to-base ridge, the same line the old shard drew.
	var tip_local := Vector2((VARIANT_TIP_U[variant] - 0.5) * width, -height)
	var base_local := Vector2(width * BOX_BOTTOM, height * BOX_BOTTOM)
	var a := center + tip_local.rotated(angle)
	var b := center + base_local.rotated(angle)
	var glint := _glints[index]
	var span := maxf(a.distance_to(b), 0.5)
	var thickness := maxf(1.6, _unit * 3.0)
	glint.visible = true
	glint.position = (a + b) * 0.5
	glint.rotation = (b - a).angle()
	glint.scale = Vector2(span * 1.1, thickness) / float(GLOW_SIZE)
	glint.modulate = Color(1.0, 0.82, 0.51, clampf(opacity * heat * 0.8, 0.0, 1.0))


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


# Faceted silhouette mask in unit UV space, supersampled 2x2 for soft edges.
func _make_shard_texture(variant: int) -> Texture2D:
	var tip := Vector2(VARIANT_TIP_U[variant], 0.0)
	var right := Vector2(RIGHT_SHOULDER_U, LEFT_SHOULDER_V)
	var base := Vector2(BASE_U, 1.0)
	var left := Vector2(LEFT_SHOULDER_U, LEFT_SHOULDER_V)
	var poly := PackedVector2Array([tip, right, base, left])
	var image := Image.create(SHARD_SIZE, SHARD_SIZE, false, Image.FORMAT_RGBA8)
	for y in range(SHARD_SIZE):
		for x in range(SHARD_SIZE):
			var total := Color(0.0, 0.0, 0.0, 0.0)
			for sy in range(2):
				for sx in range(2):
					var p := Vector2(float(x) + 0.25 + 0.5 * float(sx), float(y) + 0.25 + 0.5 * float(sy)) / float(SHARD_SIZE)
					if not _inside_convex(p, poly):
						continue
					var sample_colour := Color(0.0, 0.0, 0.0, 1.0)
					if p.y > SHARD_BASE_V:
						sample_colour.b = 1.0
					elif (base - tip).cross(p - tip) > 0.0:
						sample_colour.r = 1.0
					else:
						sample_colour.g = 1.0
					total += sample_colour
			image.set_pixel(x, y, Color(total.r * 0.25, total.g * 0.25, total.b * 0.25, total.a * 0.25))
	return ImageTexture.create_from_image(image)


func _inside_convex(p: Vector2, poly: PackedVector2Array) -> bool:
	var positive := 0
	var negative := 0
	for i in range(poly.size()):
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var side := (b - a).cross(p - a)
		if side > 0.0:
			positive += 1
		elif side < 0.0:
			negative += 1
	return positive == 0 or negative == 0
