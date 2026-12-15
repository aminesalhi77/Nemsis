extends Node2D
## Dedicated Prism / attack_prism Spectrum Fracture presentation (PL3).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## Every layer is sampled by the native library from the authored clip timing, so
## scrubbing or replaying the attack gives the same frame. The beam glow is a
## shader on a field rotated to the beam. The contact, floor and crystal layers
## stay unrotated so they never tilt with the aim.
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
# Ring tints are ordered red, green, blue so the offset rings separate like a prism.
const RING_TINTS := [Color(1.0, 0.42, 0.42), Color(0.46, 1.0, 0.56), Color(0.5, 0.62, 1.0)]
const CORE_TINT := Color(1.0, 0.97, 0.9)
const CRYSTAL_TINT := Color(0.84, 0.94, 1.0)
const FLARE_TINT := Color(1.0, 1.0, 0.96)
const SHAFT_TINT := Color(0.9, 0.96, 1.0)
const SATURATION := 0.62

var _native: RefCounted
var _mobile := false
var _unit := 1.0
var _beam_angle := 0.0
var _beam_distance := 0.0
var _socket := Vector2.ZERO
var _target := Vector2.ZERO
var _feet := Vector2.ZERO
var _axis: Node2D
var _field: ColorRect
var _socket_root: Node2D
var _floor: Node2D
var _contact: Node2D
var _motes_layer: Node2D
var _bands_layer: Node2D
var _riders_layer: Node2D
var _crystal_layer: Node2D
var _contact_glow: Node2D
var _shafts_layer: Node2D
var _burst_layer: Node2D
var _rings_layer: Node2D
var _flares_layer: Node2D
var _caustic_layer: Node2D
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
var _seconds := 0.0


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
	_floor = Node2D.new()
	_floor.name = "PrismFloor"
	add_child(_floor)
	_socket_root = Node2D.new()
	_socket_root.name = "PrismSocket"
	add_child(_socket_root)
	_crystal_layer = _make_layer("PrismCrystal", _socket_root, _draw_crystal)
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
	_motes_layer = _make_layer("PrismMotes", _axis, _draw_motes)
	_bands_layer = _make_layer("PrismBands", _axis, _draw_bands)
	_riders_layer = _make_layer("PrismRiders", _axis, _draw_riders)
	_contact = Node2D.new()
	_contact.name = "PrismContact"
	add_child(_contact)
	_contact_glow = _make_layer("PrismContactGlow", _contact, _draw_contact_glow)
	_rings_layer = _make_layer("PrismRings", _contact, _draw_rings)
	_shafts_layer = _make_layer("PrismShafts", _contact, _draw_shafts)
	_burst_layer = _make_layer("PrismBurst", _contact, _draw_burst)
	_flares_layer = _make_layer("PrismFlares", _contact, _draw_flares)
	_caustic_layer = _make_layer("PrismCaustic", _floor, _draw_caustic)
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
	_seconds = seconds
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
	_redraw_layers()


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


func _redraw_layers() -> void:
	_floor.queue_redraw()
	_crystal_layer.queue_redraw()
	_motes_layer.queue_redraw()
	_bands_layer.queue_redraw()
	_riders_layer.queue_redraw()
	_contact_glow.queue_redraw()
	_rings_layer.queue_redraw()
	_shafts_layer.queue_redraw()
	_burst_layer.queue_redraw()
	_flares_layer.queue_redraw()
	_caustic_layer.queue_redraw()


func _make_layer(layer_name: String, parent: Node, draw_callback: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.name = layer_name
	parent.add_child(layer)
	if draw_callback.is_valid():
		layer.draw.connect(draw_callback)
	return layer


func _spectrum(hue: float, alpha: float) -> Color:
	return Color.from_hsv(fposmod(hue, 1.0), SATURATION, 1.0, clampf(alpha, 0.0, 1.0))


func _step(count: int) -> int:
	return 2 if _mobile else 1


# Draw one polyline strand from a point packet (x, y, width, alpha) with a tint.
func _strand(canvas: Node2D, data: PackedFloat32Array, offset: int, count: int, tint: Color, width_scale: float, alpha_scale: float) -> void:
	if data.size() < offset + count * 4 or count < 2:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var width := 0.0
	for i in range(count):
		var k := offset + i * 4
		points.append(Vector2(data[k], data[k + 1]) * _unit)
		colors.append(Color(tint.r, tint.g, tint.b, clampf(data[k + 3] * alpha_scale, 0.0, 1.0)))
		width += data[k + 2]
	width /= float(count)
	canvas.draw_polyline_colors(points, colors, maxf(width * width_scale * _unit, 1.0))


# Draw a closed ring from a point packet, with a per-ring tint.
func _ring_strand(canvas: Node2D, data: PackedFloat32Array, offset: int, count: int, tint: Color, width_scale: float) -> void:
	if data.size() < offset + count * 4 or count < 3:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var width := 0.0
	for i in range(count + 1):
		var k := offset + (i % count) * 4
		points.append(Vector2(data[k], data[k + 1]) * _unit)
		colors.append(Color(tint.r, tint.g, tint.b, clampf(data[k + 3], 0.0, 1.0)))
		width += data[k + 2]
	width /= float(count)
	canvas.draw_polyline_colors(points, colors, maxf(width * width_scale * _unit, 1.0))


# Draw a particle packet (x, y, alpha, size, hue) as spectrum-coloured dots.
func _particles(canvas: Node2D, data: PackedFloat32Array, count: int, size_scale: float) -> void:
	var step := _step(count)
	for i in range(0, count, step):
		var k := i * 5
		if data.size() < k + 5:
			return
		var alpha := data[k + 2]
		if alpha <= 0.01:
			continue
		canvas.draw_circle(Vector2(data[k], data[k + 1]) * _unit, maxf(data[k + 3] * size_scale * _unit, 0.6), _spectrum(data[k + 4], alpha))


# Draw a shard packet (x, y, angle, length, alpha) as a short line.
func _shards(canvas: Node2D, data: PackedFloat32Array, count: int, tint: Color, width: float) -> void:
	for i in range(count):
		var k := i * 5
		if data.size() < k + 5:
			return
		var alpha := data[k + 4]
		var length := data[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var start := Vector2(data[k], data[k + 1]) * _unit
		var dir := Vector2.from_angle(data[k + 2])
		canvas.draw_line(start, start + dir * length, Color(tint.r, tint.g, tint.b, alpha), maxf(width * _unit, 1.0))


func _draw_caustic() -> void:
	for l in range(CAUSTIC_LINES):
		var hue := float(l) / float(CAUSTIC_LINES)
		_strand(_caustic_layer, _caustic, l * CAUSTIC_POINTS * 4, CAUSTIC_POINTS, _spectrum(hue, 1.0), 1.0, 1.0)


func _draw_crystal() -> void:
	for k in range(3):
		var base := k * 3 * 4
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for v in range(3):
			var o := base + v * 4
			points.append(Vector2(_crystal[o], _crystal[o + 1]) * _unit)
			colors.append(Color(CRYSTAL_TINT.r, CRYSTAL_TINT.g, CRYSTAL_TINT.b, clampf(_crystal[o + 3], 0.0, 1.0)))
		_crystal_layer.draw_polygon(points, colors)
		var edge := Color(CRYSTAL_TINT.r, CRYSTAL_TINT.g, CRYSTAL_TINT.b, clampf(_crystal[base + 3] * 1.4, 0.0, 1.0))
		_crystal_layer.draw_polyline(PackedVector2Array([points[1], points[2]]), edge, maxf(_crystal[base + 2] * _unit, 1.0))


func _draw_motes() -> void:
	_particles(_motes_layer, _motes, MOTE_COUNT, 1.0)


func _draw_bands() -> void:
	for b in range(BAND_COUNT):
		var tint := _spectrum(float(b) / float(BAND_COUNT), 1.0)
		var offset := b * BAND_POINTS * 4
		_strand(_bands_layer, _bands, offset, BAND_POINTS, tint, 2.6, 0.45)
		_strand(_bands_layer, _bands, offset, BAND_POINTS, tint, 1.0, 1.0)
	_strand(_bands_layer, _core, 0, CORE_POINTS, CORE_TINT, 0.9, 1.0)


func _draw_riders() -> void:
	for i in range(RIDER_COUNT):
		var k := i * 5
		if _riders.size() < k + 5:
			return
		var alpha := _riders[k + 4]
		var length := _riders[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var start := Vector2(_riders[k], _riders[k + 1]) * _unit
		var dir := Vector2.from_angle(_riders[k + 2])
		var hue := float(i) / float(RIDER_COUNT)
		_riders_layer.draw_line(start, start + dir * length, _spectrum(hue, alpha), maxf(1.6 * _unit, 1.0))


func _draw_contact_glow() -> void:
	var alpha := 0.0
	if _lights.size() >= LIGHT_COUNT * 5:
		alpha = _lights[(LIGHT_COUNT - 1) * 5 + 2]
	if alpha <= 0.01:
		return
	for ring in range(3):
		var radius := (18.0 + float(ring) * 16.0) * _unit
		_contact_glow.draw_circle(Vector2.ZERO, radius, Color(CORE_TINT.r, CORE_TINT.g, CORE_TINT.b, alpha * (0.35 - float(ring) * 0.09)))


func _draw_rings() -> void:
	for r in range(RING_COUNT):
		_ring_strand(_rings_layer, _rings, r * RING_POINTS * 4, RING_POINTS, RING_TINTS[r], 1.0)


func _draw_shafts() -> void:
	for i in range(SHAFT_COUNT):
		var k := i * 5
		if _shafts.size() < k + 5:
			return
		var alpha := _shafts[k + 4]
		var length := _shafts[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.5:
			continue
		var dir := Vector2.from_angle(_shafts[k + 2])
		var side := dir.orthogonal() * 3.0 * _unit
		var colour := Color(SHAFT_TINT.r, SHAFT_TINT.g, SHAFT_TINT.b, alpha * 0.5)
		_shafts_layer.draw_polygon(PackedVector2Array([side, dir * length, -side]), PackedColorArray([colour, colour, colour]))


func _draw_burst() -> void:
	_particles(_burst_layer, _burst, BURST_COUNT, 1.0)


func _draw_flares() -> void:
	_shards(_flares_layer, _flares, FLARE_COUNT, FLARE_TINT, 2.0)
