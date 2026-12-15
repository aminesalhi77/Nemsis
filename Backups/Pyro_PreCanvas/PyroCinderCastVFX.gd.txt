extends Node2D
## Dedicated Pyro / attack_pyro Cinder Cast presentation (PL6).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The orb charges with a hot coil, then a cinder bolt leaves the orb and flies toward
## the target. Bolt space is rotated to face the target, so a bolt aimed high, low or
## across the field reads correctly. The floor rings stay under the Pyro's feet, and the
## scorch, impact rings and sparks stay at the contact point, unrotated.
## The native library samples every layer from the authored clip, so replaying or
## scrubbing the attack gives the same frame.
##
## Coordinate spaces match pyro_cinder_cast.h: bolt space has its origin at the orb
## socket, +x toward the target. Floor space is at the Pyro's feet. Contact space is at
## the target.

const BoltShader: Shader = preload("res://Assets/VFX/Shaders/PyroCinderCast.gdshader")
const NATIVE_CLASS := "NemsisPyroCinderCast"
const REQUIRED_METHODS := [
	"sample_charge", "sample_motes", "sample_bolt", "sample_wisps", "sample_embers",
	"sample_smoke", "sample_launch", "sample_floor", "sample_rings", "sample_scorch",
	"sample_sparks", "sample_lights",
]
const CHARGE_RINGS := 3
const CHARGE_POINTS := 20
const MOTE_COUNT := 10
const BOLT_COLUMNS := 25
const WISP_COUNT := 12
const EMBER_COUNT := 20
const SMOKE_COUNT := 12
const LAUNCH_COUNT := 14
const FLOOR_RINGS := 3
const FLOOR_POINTS := 33
const IMPACT_RINGS := 2
const IMPACT_POINTS := 32
const SCORCH_POINTS := 28
const SPARK_COUNT := 18
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the glow reaches a little past both ends of the bolt.
const PAD := 14.0
const FIELD_HEIGHT := 56.0
const CORE := Color(1.0, 0.86, 0.5)
const HOT := Color(1.0, 0.36, 0.08)
const EMBER := Color(1.0, 0.7, 0.3)
const FLOOR_TINT := Color(1.0, 0.45, 0.15)
const SMOKE := Color(0.24, 0.12, 0.07)
const SCORCH_TINT := Color(0.08, 0.04, 0.03)
const EMBER_SATURATION := 0.85
# Fire enhancement: embers are drawn larger so they read as sparks lifting off the flame.
const EMBER_SIZE_SCALE := 1.5
const MOTE_SATURATION := 0.8

var _native: RefCounted
var _mobile := false
var _unit := 1.0
# True before the authored contact frame. Pre-contact lights carry the "windup" tag.
var _pre_contact := false
var _home := Vector2.ZERO
var _feet := Vector2.ZERO
var _target := Vector2.ZERO
var _angle := 0.0
var _distance := MIN_DISTANCE
var _bolt_root: Node2D
var _field: ColorRect
var _floor: Node2D
var _contact: Node2D
var _smoke_layer: Node2D
var _bolt_layer: Node2D
var _wisp_layer: Node2D
var _ember_layer: Node2D
var _launch_layer: Node2D
var _mote_layer: Node2D
var _charge_layer: Node2D
var _floor_layer: Node2D
var _scorch_layer: Node2D
var _ring_layer: Node2D
var _spark_layer: Node2D
var _charge := PackedFloat32Array()
var _motes := PackedFloat32Array()
var _bolt := PackedFloat32Array()
var _wisps := PackedFloat32Array()
var _embers := PackedFloat32Array()
var _smoke := PackedFloat32Array()
var _launch := PackedFloat32Array()
var _floor_rings := PackedFloat32Array()
var _rings := PackedFloat32Array()
var _scorch := PackedFloat32Array()
var _sparks := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Pyro Cinder Cast requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Pyro Cinder Cast native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_bolt_root = Node2D.new()
	_bolt_root.name = "PyroBolt"
	add_child(_bolt_root)
	_field = ColorRect.new()
	_field.name = "PyroBoltField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = BoltShader
	_field.material = field_material
	_bolt_root.add_child(_field)
	# Draw order in bolt space, back to front: smoke, bolt, wisps, embers, launch, motes, coil.
	_smoke_layer = _make_layer("PyroSmoke", _bolt_root, _draw_smoke)
	_bolt_layer = _make_layer("PyroBolt", _bolt_root, _draw_bolt)
	_wisp_layer = _make_layer("PyroWisps", _bolt_root, _draw_wisps)
	_ember_layer = _make_layer("PyroEmbers", _bolt_root, _draw_embers)
	_launch_layer = _make_layer("PyroLaunch", _bolt_root, _draw_launch)
	_mote_layer = _make_layer("PyroMotes", _bolt_root, _draw_motes)
	_charge_layer = _make_layer("PyroCoil", _bolt_root, _draw_charge)
	_floor = Node2D.new()
	_floor.name = "PyroFloor"
	add_child(_floor)
	_floor_layer = _make_layer("PyroFloorRings", _floor, _draw_floor)
	_contact = Node2D.new()
	_contact.name = "PyroContact"
	add_child(_contact)
	_scorch_layer = _make_layer("PyroScorch", _contact, _draw_scorch)
	_ring_layer = _make_layer("PyroImpactRings", _contact, _draw_rings)
	_spark_layer = _make_layer("PyroSparks", _contact, _draw_sparks)
	return true


## Sample every layer at the given clip time. The socket is the orb, the feet are the
## Pyro's feet, and the target is the contact point. All are in the VFX canvas, as the
## composer's commands are (AttackVFX passes them through to_local).
func sample(seconds: float, spec: Dictionary, home: Vector2, target: Vector2, feet: Vector2, unit: float, enabled: bool) -> void:
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field):
		hide()
		return
	var timing := _read_timing(spec)
	if timing.is_empty():
		hide()
		return
	var delta := target - home
	_unit = clampf(unit, 0.2, 4.0)
	_home = home
	_feet = feet
	_target = target
	_angle = delta.angle() if delta.length() > 0.001 else 0.0
	_distance = clampf(delta.length() / _unit, MIN_DISTANCE, MAX_DISTANCE)
	var frame := seconds * float(timing["fps"])
	_pre_contact = seconds < float(timing["impact"]) / float(timing["fps"])
	if not _sample_layers(frame, timing):
		hide()
		return
	show()
	_update_bolt(seconds, timing, frame)
	_redraw_layers()


## Warm lights for battle lighting: the bolt head while it flies, the contact flash, and
## the launch flare at the orb. Surge-space lights are rotated to the target here.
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
		var position := _home + local.rotated(_angle)
		var diameter := _lights[k + 3] * _unit
		var colour := Color.from_hsv(fposmod(_lights[k + 4], 1.0), 0.6, 1.0, clampf(strength, 0.0, 1.0))
		commands.append({
			"kind": "sprite",
			"texture": "glow",
			"position": position,
			"size": Vector2.ONE * diameter,
			"angle": 0.0,
			"color": colour,
			"blend": "add",
			"role": "windup" if _pre_contact else role,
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
	var d := _distance
	_charge = _native.call("sample_charge", frame, fps, release, impact, end, d)
	_motes = _native.call("sample_motes", frame, fps, release, impact, end, d)
	_bolt = _native.call("sample_bolt", frame, fps, release, impact, end, d)
	_wisps = _native.call("sample_wisps", frame, fps, release, impact, end, d)
	_embers = _native.call("sample_embers", frame, fps, release, impact, end, d)
	_smoke = _native.call("sample_smoke", frame, fps, release, impact, end, d)
	_launch = _native.call("sample_launch", frame, fps, release, impact, end, d)
	_floor_rings = _native.call("sample_floor", frame, fps, release, impact, end, d)
	_rings = _native.call("sample_rings", frame, fps, release, impact, end, d)
	_scorch = _native.call("sample_scorch", frame, fps, release, impact, end, d)
	_sparks = _native.call("sample_sparks", frame, fps, release, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, end, d)
	return _charge.size() == CHARGE_RINGS * CHARGE_POINTS * 4 \
		and _motes.size() == MOTE_COUNT * 5 \
		and _bolt.size() == 2 * BOLT_COLUMNS * 4 \
		and _wisps.size() == WISP_COUNT * 5 \
		and _embers.size() == EMBER_COUNT * 5 \
		and _smoke.size() == SMOKE_COUNT * 5 \
		and _launch.size() == LAUNCH_COUNT * 5 \
		and _floor_rings.size() == FLOOR_RINGS * FLOOR_POINTS * 4 \
		and _rings.size() == IMPACT_RINGS * IMPACT_POINTS * 4 \
		and _scorch.size() == SCORCH_POINTS * 4 \
		and _sparks.size() == SPARK_COUNT * 5 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_bolt(seconds: float, timing: Dictionary, frame: float) -> void:
	_bolt_root.position = _home
	_bolt_root.rotation = _angle
	_floor.position = _feet
	_contact.position = _target
	var span_frames := maxf(float(timing["impact"]) - float(timing["release"]), 0.001)
	var progress := clampf((frame - float(timing["release"])) / span_frames, 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	# The glow ramps in with the bolt and dissolves by the clip end.
	_intensity = clampf(minf(progress * 4.0, 1.0) * (1.0 - dissolve), 0.0, 1.0)
	var span := _distance + PAD * 2.0
	var height := FIELD_HEIGHT * _unit
	_field.position = Vector2(-PAD * _unit, -height * 0.5)
	_field.size = Vector2(span * _unit, height)
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("intensity", _intensity)
	mat.set_shader_parameter("time_seconds", seconds)
	mat.set_shader_parameter("start_fraction", PAD / span)
	mat.set_shader_parameter("head_fraction", (PAD + _distance * progress) / span)


func _redraw_layers() -> void:
	_smoke_layer.queue_redraw()
	_bolt_layer.queue_redraw()
	_wisp_layer.queue_redraw()
	_ember_layer.queue_redraw()
	_launch_layer.queue_redraw()
	_mote_layer.queue_redraw()
	_charge_layer.queue_redraw()
	_floor_layer.queue_redraw()
	_scorch_layer.queue_redraw()
	_ring_layer.queue_redraw()
	_spark_layer.queue_redraw()


func _make_layer(layer_name: String, parent: Node, draw_callback: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.name = layer_name
	parent.add_child(layer)
	if draw_callback.is_valid():
		layer.draw.connect(draw_callback)
	return layer


# Draw one open polyline from a point packet (x, y, width, alpha).
func _strand(canvas: Node2D, data: PackedFloat32Array, offset: int, count: int, tint: Color, width_scale: float, alpha_scale: float) -> void:
	if count < 2 or data.size() < offset + count * 4:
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


# Draw a closed ring from a point packet. Per-point alpha leaves gaps.
func _ring(canvas: Node2D, data: PackedFloat32Array, offset: int, count: int, tint: Color, width_scale: float) -> void:
	if count < 3 or data.size() < offset + count * 4:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var width := 0.0
	for i in range(count):
		width += data[offset + i * 4 + 2]
	width /= float(count)
	for i in range(count + 1):
		var k := offset + (i % count) * 4
		points.append(Vector2(data[k], data[k + 1]) * _unit)
		colors.append(Color(tint.r, tint.g, tint.b, clampf(data[k + 3], 0.0, 1.0)))
	canvas.draw_polyline_colors(points, colors, maxf(width * width_scale * _unit, 1.0))


func _draw_smoke() -> void:
	var step := 2 if _mobile else 1
	for i in range(0, SMOKE_COUNT, step):
		_draw_mote(_smoke_layer, _smoke, i * 5, SMOKE, 0.0)


func _draw_bolt() -> void:
	if _bolt.size() < 2 * BOLT_COLUMNS * 4:
		return
	# The halo is the second strand (points BOLT_COLUMNS..2*BOLT_COLUMNS-1), then the core.
	_strand(_bolt_layer, _bolt, BOLT_COLUMNS * 4, BOLT_COLUMNS, HOT, 1.0, 1.0)
	_strand(_bolt_layer, _bolt, 0, BOLT_COLUMNS, CORE, 1.0, 1.0)


func _draw_wisps() -> void:
	var step := 2 if _mobile else 1
	for i in range(0, WISP_COUNT, step):
		_draw_mote(_wisp_layer, _wisps, i * 5, EMBER, 0.6)


func _draw_embers() -> void:
	for i in range(EMBER_COUNT):
		_draw_mote(_ember_layer, _embers, i * 5, HOT, 1.0, EMBER_SATURATION, EMBER_SIZE_SCALE)


func _draw_launch() -> void:
	for i in range(LAUNCH_COUNT):
		var k := i * 5
		var alpha := _launch[k + 4]
		var length := _launch[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var base := Vector2(_launch[k], _launch[k + 1]) * _unit
		var dir := Vector2.from_angle(_launch[k + 2])
		_launch_layer.draw_line(base, base + dir * length, Color(CORE.r, CORE.g, CORE.b, alpha), maxf(1.4 * _unit, 1.0))


func _draw_motes() -> void:
	for i in range(MOTE_COUNT):
		_draw_mote(_mote_layer, _motes, i * 5, CORE, 0.7, MOTE_SATURATION)


func _draw_charge() -> void:
	for r in range(CHARGE_RINGS):
		var tint := HOT.lerp(CORE, float(r) / float(CHARGE_RINGS))
		_strand(_charge_layer, _charge, r * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.2, 1.0)


func _draw_floor() -> void:
	for r in range(FLOOR_RINGS):
		_ring(_floor_layer, _floor_rings, r * FLOOR_POINTS * 4, FLOOR_POINTS, FLOOR_TINT, 1.0)


func _draw_scorch() -> void:
	if _scorch.size() < SCORCH_POINTS * 4:
		return
	# Fill the dark mark from its closed ring. The last point repeats the first, so skip it.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(SCORCH_POINTS - 1):
		var k := i * 4
		points.append(Vector2(_scorch[k], _scorch[k + 1]) * _unit)
		colors.append(Color(SCORCH_TINT.r, SCORCH_TINT.g, SCORCH_TINT.b, clampf(_scorch[k + 3], 0.0, 1.0)))
	_scorch_layer.draw_polygon(points, colors)


func _draw_rings() -> void:
	for r in range(IMPACT_RINGS):
		_ring(_ring_layer, _rings, r * IMPACT_POINTS * 4, IMPACT_POINTS, HOT, 1.1)


func _draw_sparks() -> void:
	for i in range(SPARK_COUNT):
		var k := i * 5
		var alpha := _sparks[k + 4]
		var length := _sparks[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var base := Vector2(_sparks[k], _sparks[k + 1]) * _unit
		var dir := Vector2.from_angle(_sparks[k + 2])
		_spark_layer.draw_line(base, base + dir * length, Color(EMBER.r, EMBER.g, EMBER.b, alpha), maxf(1.6 * _unit, 1.0))


# Draw one soft mote from a particle packet (x, y, alpha, size, hue). The hue is
# blended toward the base tint by `hue_mix` when the native hue is not used.
func _draw_mote(canvas: Node2D, data: PackedFloat32Array, k: int, base: Color, hue_mix: float, saturation: float = 0.9, size_scale: float = 1.0) -> void:
	if data.size() < k + 5:
		return
	var alpha := data[k + 2]
	if alpha <= 0.01:
		return
	var radius := maxf(data[k + 3] * size_scale * _unit, 0.6)
	var hued := Color.from_hsv(fposmod(data[k + 4], 1.0), saturation, 1.0, clampf(alpha, 0.0, 1.0))
	var colour := base.lerp(hued, hue_mix)
	colour.a = clampf(alpha, 0.0, 1.0)
	canvas.draw_circle(Vector2(data[k], data[k + 1]) * _unit, radius, colour)
