extends Node2D
## The native sampler owns timing and placement. This renderer draws a bounded
## set of translucent spectral wisps and fine motes, never gameplay objects.
##
## Canvas-free: each wisp is one stretched soft glow (normal blend) with a small
## additive core, and each mote is one stretched glow. Every index owns its own
## pooled sprites, which are set or hidden each frame.
const STRIDE := 8
const COUNT := 36
const GLOW_SIZE := 64
# A soft radial glow fades toward its edge, so its visible shape is about half
# its diameter. Diameters are scaled by this to match the old shape sizes.
const GLOW_VISIBLE_RATIO := 2.0

var _packet := PackedFloat32Array()
var _unit := 1.0
var _mobile := false
var _built := false
var _body: Array[Sprite2D] = []
var _core: Array[Sprite2D] = []
var _glow: Texture2D
var _additive: CanvasItemMaterial


func configure(mobile: bool) -> void:
	_mobile = mobile
	z_index = 3


func sample(packet: PackedFloat32Array, unit: float) -> void:
	if packet.size() != COUNT * STRIDE or not is_finite(unit) or unit <= 0.0:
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
	for index in range(COUNT):
		_body.append(_make_sprite(false))
		_core.append(_make_sprite(true))


func _make_sprite(additive: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = _glow
	if additive:
		sprite.material = _additive
	sprite.visible = false
	add_child(sprite)
	return sprite


func _hide_all() -> void:
	for index in range(COUNT):
		_body[index].visible = false
		_core[index].visible = false


func _apply() -> void:
	_hide_all()
	for index in range(COUNT):
		# The contact silhouette stays intact on mobile; thin secondary motes.
		if _mobile and index >= 20 and index % 2 == 1:
			continue
		var offset := index * STRIDE
		var alpha := clampf(_packet[offset + 3], 0.0, 1.0)
		if alpha <= 0.01:
			continue
		var center := Vector2(_packet[offset], _packet[offset + 1]) * _unit
		var size := _packet[offset + 2] * _unit
		var stretch := _packet[offset + 4]
		var angle := _packet[offset + 5]
		var hue := clampf(_packet[offset + 6], 0.0, 1.0)
		var kind := int(_packet[offset + 7])
		if not is_finite(center.x) or not is_finite(center.y) or not is_finite(size) or not is_finite(stretch) or not is_finite(angle):
			continue
		if size <= 0.05 or stretch <= 0.0:
			continue
		if kind == 2:
			_place_mote(index, center, size, stretch, angle, alpha, hue)
		else:
			_place_wisp(index, center, size, stretch, angle, alpha, hue)


# Translucent teardrop: a glow elongated along its axis, with a bright core.
func _place_wisp(index: int, center: Vector2, size: float, stretch: float, angle: float, alpha: float, hue: float) -> void:
	var radius := size * 0.5
	var length := size * stretch
	var body := _body[index]
	var body_centre := center + Vector2(0.0, -0.44 * length).rotated(angle)
	var body_colour := Color(0.42 + hue * 0.12, 0.83 + hue * 0.08, 0.55 + hue * 0.10, alpha * 0.42)
	_set_glow(body, body_centre, angle, Vector2(size, length * 1.12) * GLOW_VISIBLE_RATIO, body_colour)
	var core := _core[index]
	var core_centre := center + Vector2(radius * 0.08, -length * 0.45).rotated(angle)
	var core_diameter := maxf(0.65, radius * 0.12) * 2.0 * GLOW_VISIBLE_RATIO
	_set_glow(core, core_centre, angle, Vector2(core_diameter, core_diameter), Color(0.74, 0.98, 0.69, alpha * 0.28))


# Fine diamond mote: a small glow stretched from its tip to its base.
func _place_mote(index: int, center: Vector2, size: float, stretch: float, angle: float, alpha: float, hue: float) -> void:
	var body := _body[index]
	var mote_centre := center + Vector2(0.0, (0.5 * size - size * stretch) * 0.5).rotated(angle)
	var mote_colour := Color(0.53 + hue * 0.15, 0.90, 0.53 + hue * 0.12, alpha * 0.75)
	_set_glow(body, mote_centre, angle, Vector2(0.6 * size, (stretch + 0.5) * size) * GLOW_VISIBLE_RATIO, mote_colour)


func _set_glow(sprite: Sprite2D, at: Vector2, angle: float, diameter: Vector2, colour: Color) -> void:
	sprite.visible = true
	sprite.position = at
	sprite.rotation = angle
	sprite.scale = diameter / float(GLOW_SIZE)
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
