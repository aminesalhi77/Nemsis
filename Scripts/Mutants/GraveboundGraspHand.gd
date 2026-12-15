extends Node2D
## Draws the native-sampled spectral hand in attack-local space.
##
## Canvas-free: each finger segment is three pooled sprites that share one soft
## glow texture, stretched along the segment: a dark outline and a translucent
## spectral body (both normal blend) and a narrow additive glint. Each knuckle
## is one additive glow disc. Every sprite is set or hidden each frame, so a
## skipped finger or faded segment never keeps a stale pose.
const FINGERS := 5
const JOINTS := 6
const STRIDE := 4
const SEGMENTS := FINGERS * (JOINTS - 1)
const GLOW_SIZE := 64
# A soft radial glow fades toward its edge, so its visible stroke is about half
# its diameter. Diameters are scaled by this to match the old line widths.
const GLOW_VISIBLE_RATIO := 2.0

var _packet := PackedFloat32Array()
var _unit := 1.0
var _mobile := false
var _built := false
var _outline: Array[Sprite2D] = []
var _body: Array[Sprite2D] = []
var _glint: Array[Sprite2D] = []
var _knuckle: Array[Sprite2D] = []
var _glow: Texture2D
var _additive: CanvasItemMaterial


func configure(mobile: bool) -> void:
	_mobile = mobile
	z_index = 2


func sample(packet: PackedFloat32Array, unit: float) -> void:
	if packet.size() != FINGERS * JOINTS * STRIDE or not is_finite(unit) or unit <= 0.0:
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
	for slot in range(SEGMENTS):
		_outline.append(_make_sprite(false))
		_body.append(_make_sprite(false))
		_glint.append(_make_sprite(true))
	for finger in range(FINGERS):
		_knuckle.append(_make_sprite(true))


func _make_sprite(additive: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _glow
	if additive:
		sprite.material = _additive
	sprite.visible = false
	add_child(sprite)
	return sprite


func _apply() -> void:
	_hide_all()
	for finger in range(FINGERS):
		if _mobile and finger == 1:
			continue
		for joint in range(JOINTS - 1):
			var i := (finger * JOINTS + joint) * STRIDE
			var j := i + STRIDE
			var start := Vector2(_packet[i], _packet[i + 1]) * _unit
			var end := Vector2(_packet[j], _packet[j + 1]) * _unit
			var width := maxf(0.0, _packet[i + 2]) * _unit
			var alpha := clampf(_packet[i + 3], 0.0, 1.0)
			if not is_finite(start.x) or not is_finite(start.y) or not is_finite(end.x) or not is_finite(end.y) or not is_finite(width):
				continue
			if width < 0.05 or alpha < 0.01 or start.distance_squared_to(end) < 0.001:
				continue
			var slot := finger * (JOINTS - 1) + joint
			_place_segment(slot, start, end, width, alpha)
			if joint == JOINTS - 2:
				_place_knuckle(finger, end, width, alpha)


# Hide every sprite before placing this frame's pose.
func _hide_all() -> void:
	for slot in range(SEGMENTS):
		_outline[slot].visible = false
		_body[slot].visible = false
		_glint[slot].visible = false
	for finger in range(FINGERS):
		_knuckle[finger].visible = false


# Dark outline, translucent spectral body, narrow etched glint.
func _place_segment(slot: int, start: Vector2, end: Vector2, width: float, alpha: float) -> void:
	var span := maxf(start.distance_to(end), 0.5)
	var angle := (end - start).angle()
	var mid := (start + end) * 0.5
	_set_stroke(_outline[slot], mid, angle, span, width * 1.9 * GLOW_VISIBLE_RATIO, Color(0.08, 0.12, 0.12, alpha * 0.48))
	_set_stroke(_body[slot], mid, angle, span, width * GLOW_VISIBLE_RATIO, Color(0.30, 0.66, 0.46, alpha * 0.62))
	_set_stroke(_glint[slot], mid, angle, span, maxf(0.7, width * 0.19) * GLOW_VISIBLE_RATIO, Color(0.72, 0.93, 0.67, alpha * 0.58))


func _place_knuckle(finger: int, at: Vector2, width: float, alpha: float) -> void:
	var knuckle := _knuckle[finger]
	var diameter := maxf(0.7, width * 0.22) * 2.0 * GLOW_VISIBLE_RATIO
	knuckle.visible = true
	knuckle.position = at
	knuckle.rotation = 0.0
	knuckle.scale = Vector2.ONE * (diameter / float(GLOW_SIZE))
	knuckle.modulate = Color(0.74, 0.96, 0.70, alpha * 0.75)


func _set_stroke(sprite: Sprite2D, at: Vector2, angle: float, span: float, diameter: float, colour: Color) -> void:
	sprite.visible = true
	sprite.position = at
	sprite.rotation = angle
	sprite.scale = Vector2(span * 1.1, diameter) / float(GLOW_SIZE)
	sprite.modulate = colour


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
