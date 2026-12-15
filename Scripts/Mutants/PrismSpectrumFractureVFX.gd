extends Node2D
## Dedicated Prism / attack_prism Spectrum Fracture presentation (PL3, canvas-free rebuild).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## Every layer is sampled by the native library from the authored clip timing, so
## scrubbing or replaying the attack gives the same frame. The beam glow is a
## shader on a field rotated to the beam. The contact, floor and crystal layers
## stay unrotated so they never tilt with the aim.
##
## Every layer is a pooled Sprite2D that shares one soft glow texture, on an additive
## material. Lines are drawn as one stretched glow per segment between consecutive points,
## so they read as continuous strokes. Each frame the native samples place the sprites, so
## no draw_* call is used.
##
## Coordinate spaces match prism_spectrum_fracture.h: beam space has its origin at
## the torso socket and +x along the beam. Contact space has its origin at the
## target. Floor space has its origin under the Prism's feet.

const FractureShader: Shader = preload("res://Assets/VFX/Shaders/PrismSpectrumFracture.gdshader")
const REQUIRED_METHODS := [
	"sample_crystal", "sample_motes", "sample_bands", "sample_core", "sample_riders",
	"sample_glints", "sample_shafts", "sample_burst", "sample_rings", "sample_flares",
	"sample_caustic", "sample_lights",
]
const NATIVE_CLASS := "NemsisPrismSpectrumFracture"
const BAND_COUNT := 5
const BAND_POINTS := 24
const CORE_POINTS := 24
const CRYSTAL_VERTS := 9
const MOTE_COUNT := 24
const RIDER_COUNT := 10
const GLINT_COUNT := 10
const SHAFT_COUNT := 8
const BURST_COUNT := 16
const RING_COUNT := 3
const RING_POINTS := 32
const FLARE_COUNT := 6
const CAUSTIC_LINES := 6
const CAUSTIC_POINTS := 20
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
const SHADER_PAD := 12.0
const FIELD_HEIGHT := 46.0
const GLOW_SIZE := 64
const RING_TINTS := [Color(1.0, 0.42, 0.42), Color(0.46, 1.0, 0.56), Color(0.5, 0.62, 1.0)]
const CORE_TINT := Color(1.0, 0.97, 0.9)
const CRYSTAL_TINT := Color(0.84, 0.94, 1.0)
const FLARE_TINT := Color(1.0, 1.0, 0.96)
const SHAFT_TINT := Color(0.9, 0.96, 1.0)
const SATURATION := 0.62
# Crystal fill: a glow at each facet centre, sized from the facet's vertices.
const CRYSTAL_FILL_SCALE := 2.4
const CRYSTAL_FILL_ALPHA := 0.5
# Shaft: a streak from the contact point, with this full width in units.
const SHAFT_WIDTH := 4.0

var _native: RefCounted
var _mobile := false
var _unit := 1.0
var _beam_angle := 0.0
var _beam_distance := 0.0
var _socket := Vector2.ZERO
var _target := Vector2.ZERO
var _feet := Vector2.ZERO
var _glow: Texture2D
var _additive: CanvasItemMaterial
var _axis: Node2D
var _field: ColorRect
var _socket_root: Node2D
var _floor: Node2D
var _contact: Node2D
var _crystal_glow_pool: Array[Sprite2D] = []
var _crystal_edge_pool: Array[Sprite2D] = []
var _mote_pool: Array[Sprite2D] = []
var _band_wide_pool: Array[Sprite2D] = []
var _band_thin_pool: Array[Sprite2D] = []
var _core_pool: Array[Sprite2D] = []
var _rider_pool: Array[Sprite2D] = []
var _contact_glow_pool: Array[Sprite2D] = []
var _ring_pool: Array[Sprite2D] = []
var _shaft_pool: Array[Sprite2D] = []
var _burst_pool: Array[Sprite2D] = []
var _flare_pool: Array[Sprite2D] = []
var _caustic_pool: Array[Sprite2D] = []
var _crystal := PackedFloat32Array()
var _motes := PackedFloat32Array()
var _bands := PackedFloat32Array()
var _core := PackedFloat32Array()
var _riders := PackedFloat32Array()
var _glints := PackedFloat32Array()
var _shafts := PackedFloat32Array()
var _burst := PackedFloat32Array()
var _rings := PackedFloat32Array()
var _flares := PackedFloat32Array()
var _caustic := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Prism Spectrum Fracture requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Prism Spectrum Fracture native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_floor = Node2D.new()
	_floor.name = "PrismFloor"
	add_child(_floor)
	_socket_root = Node2D.new()
	_socket_root.name = "PrismSocket"
	add_child(_socket_root)
	_crystal_glow_pool = _pool(_socket_root, 3)
	_crystal_edge_pool = _pool(_socket_root, 3 * 3)
	_axis = Node2D.new()
	_axis.name = "PrismBeam"
	add_child(_axis)
	_field = ColorRect.new()
	_field.name = "PrismBeamField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = FractureShader
	_field.material = field_material
	_axis.add_child(_field)
	# Draw order in beam space, back to front: motes, bands (wide then thin, then core), riders.
	_mote_pool = _pool(_axis, MOTE_COUNT)
	_band_wide_pool = _pool(_axis, BAND_COUNT * BAND_POINTS)
	_band_thin_pool = _pool(_axis, BAND_COUNT * BAND_POINTS)
	_core_pool = _pool(_axis, CORE_POINTS)
	_rider_pool = _pool(_axis, RIDER_COUNT)
	_contact = Node2D.new()
	_contact.name = "PrismContact"
	add_child(_contact)
	# Contact order, back to front: glow, rings, shafts, burst, flares.
	_contact_glow_pool = _pool(_contact, 3)
	_ring_pool = _pool(_contact, RING_COUNT * RING_POINTS)
	_shaft_pool = _pool(_contact, SHAFT_COUNT)
	_burst_pool = _pool(_contact, BURST_COUNT)
	_flare_pool = _pool(_contact, FLARE_COUNT)
	_caustic_pool = _pool(_floor, CAUSTIC_LINES * CAUSTIC_POINTS)
	return true


## Sample every layer at the given clip time. Positions are in the VFX canvas;
## socket, target and feet are already converted to that space by AttackVFX.
func sample(seconds: float, spec: Dictionary, socket: Vector2, target: Vector2, feet: Vector2, unit: float, enabled: bool) -> void:
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field):
		hide()
		return
	var timing := _read_timing(spec)
	if timing.is_empty():
		hide()
		return
	var offset := target - socket
	var distance := offset.length()
	var direction := offset.normalized() if distance > 0.01 else Vector2.RIGHT
	_unit = clampf(unit, 0.2, 4.0)
	_socket = socket
	_target = target
	_feet = feet
	_beam_angle = direction.angle()
	_beam_distance = clampf(distance / _unit, MIN_DISTANCE, MAX_DISTANCE)
	var frame := seconds * float(timing["fps"])
	if not _sample_layers(frame, timing):
		hide()
		return
	show()
	_socket_root.position = socket
	_axis.position = socket
	_axis.rotation = _beam_angle
	_contact.position = target
	_floor.position = feet
	_update_field(seconds, timing, frame)
	_apply_layers()


## Colored light sources for battle lighting, in the same VFX canvas coordinates as
## the composer's commands. AttackDirector reads these through `environment_light`.
func light_commands(role: String) -> Array:
	var commands: Array = []
	if _lights.size() < LIGHT_COUNT * 5 or not visible:
		return commands
	for i in range(LIGHT_COUNT):
		var k := i * 5
		var strength := _lights[k + 2]
		if strength <= 0.01:
			continue
		var local := Vector2(_lights[k], _lights[k + 1]) * _unit
		var position := _socket + local.rotated(_beam_angle)
		if i == LIGHT_COUNT - 1:
			position = _target
		var diameter := _lights[k + 3] * _unit
		var colour := Color.from_hsv(fposmod(_lights[k + 4], 1.0), SATURATION, 1.0, clampf(strength, 0.0, 1.0))
		commands.append({
			"kind": "sprite",
			"texture": "glow",
			"position": position,
			"size": Vector2.ONE * diameter,
			"angle": 0.0,
			"color": colour,
			"blend": "add",
			"role": role,
			"environment_light": true,
		})
	return commands


func _read_timing(spec: Dictionary) -> Dictionary:
	var fps := float(spec.get("fps", 0.0))
	var release := float(spec.get("release", -1.0))
	var impact := float(spec.get("impact", -1.0))
	var end := float(spec.get("frames", -1.0))
	if fps <= 0.0 or release < 1.0 or impact <= release + 0.5 or end <= impact + 0.5:
		return {}
	return {"fps": fps, "release": release, "impact": impact, "end": end}


func _sample_layers(frame: float, timing: Dictionary) -> bool:
	var fps: float = timing["fps"]
	var release: float = timing["release"]
	var impact: float = timing["impact"]
	var end: float = timing["end"]
	var d := _beam_distance
	_crystal = _native.call("sample_crystal", frame, fps, release, impact, end, d)
	_motes = _native.call("sample_motes", frame, fps, release, impact, end, d)
	_bands = _native.call("sample_bands", frame, fps, release, impact, end, d)
	_core = _native.call("sample_core", frame, fps, release, impact, end, d)
	_riders = _native.call("sample_riders", frame, fps, release, impact, end, d)
	_glints = _native.call("sample_glints", frame, fps, release, impact, end, d)
	_shafts = _native.call("sample_shafts", frame, fps, release, impact, end, d)
	_burst = _native.call("sample_burst", frame, fps, release, impact, end, d)
	_rings = _native.call("sample_rings", frame, fps, release, impact, end, d)
	_flares = _native.call("sample_flares", frame, fps, release, impact, end, d)
	_caustic = _native.call("sample_caustic", frame, fps, release, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, end, d)
	return _crystal.size() == CRYSTAL_VERTS * 4 and _motes.size() == MOTE_COUNT * 5 \
		and _bands.size() == BAND_COUNT * BAND_POINTS * 4 and _core.size() == CORE_POINTS * 4 \
		and _riders.size() == RIDER_COUNT * 5 and _glints.size() == GLINT_COUNT * 5 \
		and _shafts.size() == SHAFT_COUNT * 5 and _burst.size() == BURST_COUNT * 5 \
		and _rings.size() == RING_COUNT * RING_POINTS * 4 and _flares.size() == FLARE_COUNT * 5 \
		and _caustic.size() == CAUSTIC_LINES * CAUSTIC_POINTS * 4 and _lights.size() == LIGHT_COUNT * 5


func _update_field(seconds: float, timing: Dictionary, frame: float) -> void:
	# Beam light fades with its travel and dissolves by the clip end.
	var travel := clampf((frame - float(timing["release"])) / maxf(float(timing["impact"]) - float(timing["release"]), 0.001), 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	_intensity = clampf(travel * (1.0 - dissolve) * 1.1, 0.0, 1.0)
	var length := _beam_distance * _unit
	var width := length + SHADER_PAD * 2.0 * _unit
	var height := FIELD_HEIGHT * _unit
	_field.position = Vector2(-SHADER_PAD * _unit, -height * 0.5)
	_field.size = Vector2(width, height)
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("intensity", _intensity)
	mat.set_shader_parameter("time_seconds", seconds)
	mat.set_shader_parameter("beam_start", SHADER_PAD * _unit / width)
	mat.set_shader_parameter("beam_end", (SHADER_PAD * _unit + length) / width)


## Sprite placement for every layer. Mobile skips every other mote and burst particle, as the
## old canvas layers did.
func _apply_layers() -> void:
	_apply_caustic()
	_apply_crystal()
	_apply_particles(_mote_pool, _motes, MOTE_COUNT, 1.0)
	for b in range(BAND_COUNT):
		var tint := _spectrum(float(b) / float(BAND_COUNT), 1.0)
		var offset := b * BAND_POINTS * 4
		_segments(_band_wide_pool, b * BAND_POINTS, _bands, offset, BAND_POINTS, tint, 2.6, 0.45, false)
		_segments(_band_thin_pool, b * BAND_POINTS, _bands, offset, BAND_POINTS, tint, 1.0, 1.0, false)
	_segments(_core_pool, 0, _core, 0, CORE_POINTS, CORE_TINT, 0.9, 1.0, false)
	for i in range(RIDER_COUNT):
		var hue := float(i) / float(RIDER_COUNT)
		_shard(_rider_pool[i], _riders, i * 5, _spectrum(hue, 1.0), 1.6)
	_apply_contact_glow()
	for r in range(RING_COUNT):
		_segments(_ring_pool, r * RING_POINTS, _rings, r * RING_POINTS * 4, RING_POINTS, RING_TINTS[r], 1.0, 1.0, true)
	for i in range(SHAFT_COUNT):
		_apply_shaft(i)
	_apply_particles(_burst_pool, _burst, BURST_COUNT, 1.0)
	for i in range(FLARE_COUNT):
		_shard(_flare_pool[i], _flares, i * 5, FLARE_TINT, 2.0)


# Caustic lines sit on the floor, under the Prism's feet.
func _apply_caustic() -> void:
	for l in range(CAUSTIC_LINES):
		var hue := float(l) / float(CAUSTIC_LINES)
		_segments(_caustic_pool, l * CAUSTIC_POINTS, _caustic, l * CAUSTIC_POINTS * 4, CAUSTIC_POINTS, _spectrum(hue, 1.0), 1.0, 1.0, false)


# Crystal: three facets, each with a glow fill at its centre and three edges. The bright
# edge runs from the second vertex to the third, as the old polyline did.
func _apply_crystal() -> void:
	for k in range(3):
		var base := k * 3 * 4
		var pts: Array[Vector2] = []
		var alphas: Array[float] = []
		var widths: Array[float] = []
		for v in range(3):
			var o := base + v * 4
			pts.append(Vector2(_crystal[o], _crystal[o + 1]) * _unit)
			alphas.append(clampf(_crystal[o + 3], 0.0, 1.0))
			widths.append(_crystal[o + 2] * _unit)
		var centre := (pts[0] + pts[1] + pts[2]) / 3.0
		var reach := 0.0
		for v in range(3):
			reach = maxf(reach, centre.distance_to(pts[v]))
		var mean_alpha := (alphas[0] + alphas[1] + alphas[2]) / 3.0
		_place(_crystal_glow_pool[k], centre, maxf(reach * 2.0 * CRYSTAL_FILL_SCALE, 2.0), CRYSTAL_TINT, mean_alpha * CRYSTAL_FILL_ALPHA)
		# Edges 0-1 and 2-0 are soft. Edge 1-2 is the bright highlight.
		var soft := 0.6
		_streak(_crystal_edge_pool[k * 3], pts[0], pts[1], maxf(widths[0], 1.0), CRYSTAL_TINT, (alphas[0] + alphas[1]) * 0.5 * soft)
		_streak(_crystal_edge_pool[k * 3 + 1], pts[2], pts[0], maxf(widths[2], 1.0), CRYSTAL_TINT, (alphas[2] + alphas[0]) * 0.5 * soft)
		_streak(_crystal_edge_pool[k * 3 + 2], pts[1], pts[2], maxf(widths[1], 1.0), CRYSTAL_TINT, minf((alphas[1] + alphas[2]) * 0.5 * 1.4, 1.0))


# Contact glow: three soft discs at the target. The last light's alpha drives them.
func _apply_contact_glow() -> void:
	var alpha := 0.0
	if _lights.size() >= LIGHT_COUNT * 5:
		alpha = _lights[(LIGHT_COUNT - 1) * 5 + 2]
	for ring in range(3):
		var radius := (18.0 + float(ring) * 16.0) * _unit
		_place(_contact_glow_pool[ring], Vector2.ZERO, radius * 2.0, CORE_TINT, alpha * (0.35 - float(ring) * 0.09))


# One shaft: a streak from the contact point along its direction, fading with its alpha.
func _apply_shaft(i: int) -> void:
	var sprite: Sprite2D = _shaft_pool[i]
	var k := i * 5
	if _shafts.size() < k + 5:
		sprite.visible = false
		return
	var alpha := _shafts[k + 4]
	var length := _shafts[k + 3] * _unit
	if alpha <= 0.01 or length <= 0.5:
		sprite.visible = false
		return
	var dir := Vector2.from_angle(_shafts[k + 2])
	_streak(sprite, Vector2.ZERO, dir * length, SHAFT_WIDTH * _unit, SHAFT_TINT, alpha * 0.5)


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


# Every Prism layer is a light, so every pooled sprite is additive.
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


func _spectrum(hue: float, alpha: float) -> Color:
	return Color.from_hsv(fposmod(hue, 1.0), SATURATION, 1.0, clampf(alpha, 0.0, 1.0))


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


# A stroke from a point packet (x, y, width, alpha), drawn as one stretched glow per
# segment between consecutive points, so the line stays continuous. Sprite i is the
# segment from point i to point i+1. A closed loop also joins the last point to the first.
func _segments(pool: Array[Sprite2D], start: int, data: PackedFloat32Array, offset: int, count: int, tint: Color, width_scale: float, alpha_scale: float, closed: bool) -> void:
	var segments := count if closed else count - 1
	for i in range(count):
		var sprite: Sprite2D = pool[start + i]
		var k0 := offset + i * 4
		var k1 := offset + ((i + 1) % count) * 4
		if i >= segments or data.size() < offset + count * 4:
			sprite.visible = false
			continue
		var a := Vector2(data[k0], data[k0 + 1]) * _unit
		var b := Vector2(data[k1], data[k1 + 1]) * _unit
		var width := (data[k0 + 2] + data[k1 + 2]) * 0.5 * width_scale * _unit
		var alpha := (data[k0 + 3] + data[k1 + 3]) * 0.5 * alpha_scale
		_streak(sprite, a, b, maxf(width, 1.0), tint, alpha)


# Mote packet (x, y, alpha, size, hue) as spectrum-coloured glows. Mobile skips every other one.
func _apply_particles(pool: Array[Sprite2D], data: PackedFloat32Array, count: int, size_scale: float) -> void:
	var step := 2 if _mobile else 1
	for i in range(count):
		var sprite: Sprite2D = pool[i]
		if i % step != 0:
			sprite.visible = false
			continue
		var k := i * 5
		if data.size() < k + 5:
			sprite.visible = false
			continue
		var alpha := data[k + 2]
		if alpha <= 0.01:
			sprite.visible = false
			continue
		var radius := maxf(data[k + 3] * size_scale * _unit, 0.6)
		_place(sprite, Vector2(data[k], data[k + 1]) * _unit, radius * 2.0, _spectrum(data[k + 4], 1.0), alpha)


# Shard packet (x, y, angle, length, alpha) as a short streak.
func _shard(sprite: Sprite2D, data: PackedFloat32Array, k: int, colour: Color, width: float) -> void:
	if data.size() < k + 5:
		sprite.visible = false
		return
	var alpha := data[k + 4]
	var length := data[k + 3] * _unit
	if alpha <= 0.01 or length <= 0.1:
		sprite.visible = false
		return
	var start := Vector2(data[k], data[k + 1]) * _unit
	var dir := Vector2.from_angle(data[k + 2])
	_streak(sprite, start, start + dir * length, maxf(width * _unit, 1.0), colour, alpha)
