extends Node2D
## Dedicated Skeleton King / attack_umbra Royal Eclipse presentation.
## Cosmetic only: no hits, colliders, rewards, saves or damage.
## Canvas-free rebuild: the stream, shards and motes are pooled Sprite2D glows on one soft
## glow texture, on an additive material. The seal and the stream field stay on shaders.
## Each frame the native samples place the sprites, so no draw_* call is used.
const EclipseShader: Shader = preload("res://Assets/VFX/Shaders/KingRoyalEclipse.gdshader")
const STREAM_COUNT := 36
const SHARD_COUNT := 24
const MOTE_COUNT := 40
const SHARD_SHAPE := [Vector2(-1.0, -0.35), Vector2(0.9, -0.2), Vector2(0.35, 0.55), Vector2(-0.7, 0.3)]
const GLOW_SIZE := 64
const SHARD_EDGE_COLOUR := Color(0.9, 0.86, 1.0)
const SHARD_FILL_COLOUR := Color(0.5, 0.3, 0.92)
const MOTE_COLOUR := Color(0.8, 0.7, 1.0)
const GLOW_TINT := Color(0.42, 0.18, 0.9)
const CORE_TINT := Color(0.84, 0.78, 1.0)

var _native: RefCounted
var _axis: Node2D
var _canvas: Node2D
var _field: ColorRect
var _seal_root: Node2D
var _seal: ColorRect
var _mobile := false
var _unit := 1.0
var _stream := PackedFloat32Array()
var _shards := PackedFloat32Array()
var _motes := PackedFloat32Array()
var _glow: Texture2D
var _additive: CanvasItemMaterial
var _glow_pool: Array[Sprite2D] = []
var _core_pool: Array[Sprite2D] = []
var _shard_fill_pool: Array[Sprite2D] = []
var _shard_edge_pool: Array[Sprite2D] = []
var _mote_pool: Array[Sprite2D] = []

func initialize() -> bool:
	if not ClassDB.class_exists("NemsisKingRoyalEclipse") or not ClassDB.can_instantiate("NemsisKingRoyalEclipse"):
		push_error("Royal Eclipse requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in ["sample", "sample_stream", "sample_shards", "sample_motes"]:
		if not ClassDB.class_has_method("NemsisKingRoyalEclipse", method):
			push_error("Royal Eclipse native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate("NemsisKingRoyalEclipse") as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_axis = Node2D.new()
	_axis.name = "EclipseAxis"
	add_child(_axis)
	_field = ColorRect.new()
	_field.name = "EclipseField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = EclipseShader
	_field.material = field_material
	_axis.add_child(_field)
	_canvas = Node2D.new()
	_canvas.name = "EclipseStream"
	_axis.add_child(_canvas)
	# Draw order in axis space, back to front: glow ribbon, core ribbon, shards, motes.
	_glow_pool = _pool(_canvas, STREAM_COUNT - 1)
	_core_pool = _pool(_canvas, STREAM_COUNT - 1)
	_shard_fill_pool = _pool(_canvas, SHARD_COUNT)
	_shard_edge_pool = _pool(_canvas, SHARD_COUNT * SHARD_SHAPE.size())
	_mote_pool = _pool(_canvas, MOTE_COUNT)
	_seal_root = Node2D.new()
	_seal_root.name = "EclipseSeal"
	add_child(_seal_root)
	_seal = ColorRect.new()
	_seal.name = "CrackedSeal"
	_seal.color = Color(0.0, 0.0, 0.0, 0.0)
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal_material := ShaderMaterial.new()
	seal_material.shader = EclipseShader
	seal_material.set_shader_parameter("draw_seal", true)
	_seal.material = seal_material
	_seal_root.add_child(_seal)
	hide()
	return true

func sample(seconds: float, spec: Dictionary, source: Vector2, target: Vector2, feet: Vector2, unit: float, enabled: bool) -> void:
	hide()
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field) or not is_instance_valid(_seal):
		return
	var fps := float(spec.get("fps", 0.0))
	if not is_finite(seconds) or not is_finite(fps) or fps <= 0.0 or not is_finite(unit):
		return
	var release := float(spec.get("release", -1.0))
	var impact := float(spec.get("impact", -1.0))
	var sustain := float(spec.get("sustain_end", -1.0))
	var end := float(spec.get("frames", -1.0))
	var frame := seconds * fps
	var phase: Variant = _native.call("sample", frame, fps, release, impact, sustain, end)
	if not phase is PackedFloat32Array or phase.size() != 7:
		return
	for value: float in phase:
		if not is_finite(value):
			return
	if phase[5] >= 0.999:
		return
	var delta := target - source
	var distance := delta.length()
	if not is_finite(distance) or distance < 1.0 or distance > 3000.0:
		return
	_unit = clampf(unit, 0.2, 4.0)
	var distance_units := distance / _unit
	_stream = _native.call("sample_stream", frame, fps, release, impact, sustain, end, distance_units)
	_shards = _native.call("sample_shards", frame, fps, release, impact, sustain, end, distance_units)
	_motes = _native.call("sample_motes", frame, fps, release, impact, sustain, end, distance_units)
	if not _stream is PackedFloat32Array or _stream.size() != STREAM_COUNT * 4:
		return
	if not _shards is PackedFloat32Array or _shards.size() != SHARD_COUNT * 5:
		return
	if not _motes is PackedFloat32Array or _motes.size() != MOTE_COUNT * 4:
		return
	# Axis space: staff at the origin, torso on +x. Mirrored like Gravebound Grasp.
	var padding := 120.0 * _unit
	var height := (200.0 if _mobile else 260.0) * _unit
	var width := distance + padding * 2.0
	_axis.position = source
	_axis.rotation = delta.angle()
	_axis.scale = Vector2(1.0, -1.0 if delta.x < 0.0 else 1.0)
	_field.position = Vector2(-padding, -height * 0.5)
	_field.size = Vector2(width, height)
	var field_mat := _field.material as ShaderMaterial
	field_mat.set_shader_parameter("elapsed", seconds)
	field_mat.set_shader_parameter("source_u", padding / width)
	field_mat.set_shader_parameter("target_u", (padding + distance) / width)
	field_mat.set_shader_parameter("aspect_ratio", width / height)
	field_mat.set_shader_parameter("charge", clampf(phase[0], 0.0, 1.0))
	field_mat.set_shader_parameter("reach", clampf(phase[2], 0.0, 1.0))
	field_mat.set_shader_parameter("body", clampf(phase[4], 0.0, 1.0))
	field_mat.set_shader_parameter("contact", clampf(phase[3], 0.0, 1.0))
	field_mat.set_shader_parameter("pulse", clampf(phase[6], 0.0, 1.0))
	field_mat.set_shader_parameter("fade", clampf(phase[5], 0.0, 1.0))
	field_mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	# The seal stays upright at the feet anchor rather than following the stream.
	_seal_root.position = feet
	var seal_w := 300.0 * _unit
	var seal_h := 140.0 * _unit
	_seal.position = Vector2(-seal_w * 0.5, -seal_h * 0.5)
	_seal.size = Vector2(seal_w, seal_h)
	var seal_mat := _seal.material as ShaderMaterial
	seal_mat.set_shader_parameter("elapsed", seconds)
	seal_mat.set_shader_parameter("aspect_ratio", seal_w / seal_h)
	seal_mat.set_shader_parameter("seal", clampf(phase[1], 0.0, 1.0))
	seal_mat.set_shader_parameter("fade", clampf(phase[5], 0.0, 1.0))
	seal_mat.set_shader_parameter("detail_level", 0.0 if _mobile else 1.0)
	_apply_layers()
	show()


# Every layer in axis space, converted from units to pixels.
func _apply_layers() -> void:
	_apply_stream(_glow_pool, true)
	_apply_stream(_core_pool, false)
	for i in range(SHARD_COUNT):
		_apply_shard(i)
	for i in range(MOTE_COUNT):
		var sprite: Sprite2D = _mote_pool[i]
		if _mobile and i % 2 == 1:
			sprite.visible = false
			continue
		var k := i * 4
		_place(sprite, Vector2(_motes[k], _motes[k + 1]) * _unit, _motes[k + 3] * _unit * 2.0, MOTE_COLOUR, _motes[k + 2])


# The stream as one stretched glow per segment between consecutive stream points. The
# glow pass is wider and dimmer; the core pass is thinner and brighter.
func _apply_stream(pool: Array[Sprite2D], glow: bool) -> void:
	var factor := 3.4 if glow else 1.0
	var alpha_scale := 0.35 if glow else 0.9
	var tint := GLOW_TINT if glow else CORE_TINT
	for i in range(STREAM_COUNT - 1):
		var sprite: Sprite2D = pool[i]
		var k0 := i * 4
		var k1 := k0 + 4
		var a := Vector2(_stream[k0], _stream[k0 + 1]) * _unit
		var b := Vector2(_stream[k1], _stream[k1 + 1]) * _unit
		var width := (_stream[k0 + 2] + _stream[k1 + 2]) * 0.5 * _unit * factor
		var alpha := (_stream[k0 + 3] + _stream[k1 + 3]) * 0.5 * alpha_scale
		_streak(sprite, a, b, maxf(width, 0.6), tint, alpha)


# One shard: a soft fill at its centre and four crisp edge streaks around its outline.
func _apply_shard(i: int) -> void:
	var fill: Sprite2D = _shard_fill_pool[i]
	var k := i * 5
	var shard_alpha := _shards[k + 4]
	if shard_alpha <= 0.01:
		fill.visible = false
		for e in range(SHARD_SHAPE.size()):
			_shard_edge_pool[i * SHARD_SHAPE.size() + e].visible = false
		return
	var center := Vector2(_shards[k], _shards[k + 1]) * _unit
	var size := _shards[k + 3] * _unit
	var angle := _shards[k + 2]
	var reach := size * 1.6
	_place(fill, center, reach * 2.0, SHARD_FILL_COLOUR, shard_alpha * 0.6)
	var edge_width := maxf(1.0 * _unit, 0.6)
	for e in range(SHARD_SHAPE.size()):
		var a: Vector2 = center + (SHARD_SHAPE[e] as Vector2).rotated(angle) * size
		var b: Vector2 = center + (SHARD_SHAPE[(e + 1) % SHARD_SHAPE.size()] as Vector2).rotated(angle) * size
		_streak(_shard_edge_pool[i * SHARD_SHAPE.size() + e], a, b, edge_width, SHARD_EDGE_COLOUR, shard_alpha * 0.6)


## Soft radial glow texture, built once. No draw calls.
func _make_glow_texture() -> Texture2D:
	var image := Image.create(GLOW_SIZE, GLOW_SIZE, false, Image.FORMAT_RGBA8)
	var half := float(GLOW_SIZE) * 0.5
	for y in range(GLOW_SIZE):
		for x in range(GLOW_SIZE):
			var d := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a := clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	return ImageTexture.create_from_image(image)


# Every Royal Eclipse layer is a light, so every pooled sprite is additive.
func _pool(parent: Node2D, count: int) -> Array[Sprite2D]:
	var pool: Array[Sprite2D] = []
	for i in range(count):
		var sprite := Sprite2D.new()
		sprite.texture = _glow
		sprite.material = _additive
		sprite.visible = false
		parent.add_child(sprite)
		pool.append(sprite)
	return pool


# Place one round glow at a point. Diameter is in pixels.
func _place(sprite: Sprite2D, at: Vector2, diameter: float, colour: Color, alpha: float) -> void:
	if alpha <= 0.01 or diameter <= 0.05:
		sprite.visible = false
		return
	sprite.visible = true
	sprite.position = at
	sprite.rotation = 0.0
	sprite.scale = Vector2.ONE * (diameter / float(GLOW_SIZE))
	sprite.modulate = Color(colour.r, colour.g, colour.b, clampf(alpha, 0.0, 1.0))


# Place one stretched glow between two points. Width is the full stroke width in pixels.
func _streak(sprite: Sprite2D, from: Vector2, to: Vector2, width: float, colour: Color, alpha: float) -> void:
	var delta := to - from
	var length := delta.length()
	if alpha <= 0.01 or length <= 0.05:
		sprite.visible = false
		return
	sprite.visible = true
	sprite.position = (from + to) * 0.5
	sprite.rotation = delta.angle()
	sprite.scale = Vector2(length + width * 2.0, width * 3.0) / float(GLOW_SIZE)
	sprite.modulate = Color(colour.r, colour.g, colour.b, clampf(alpha, 0.0, 1.0))
