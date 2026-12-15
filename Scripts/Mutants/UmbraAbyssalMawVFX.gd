extends Node2D
## Dedicated Umbra / attack_umbra Abyssal Maw presentation (PL9).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The mouth gathers violet charge arcs and motes until release. At release a floor halo
## opens under the feet, and a dark surge with jaw arcs and diamond motes runs from the
## mouth to the target. Contact lights arcs and rays at the target, and the surge holds to
## sustain_end before it fades. Mouth space follows the torso socket. Feet space stays on
## the ground. Contact space stays at the target. The native library samples every layer from
## the authored clip, so replaying or scrubbing the attack gives the same frame.

const SurgeShader: Shader = preload("res://Assets/VFX/Shaders/UmbraAbyssalMaw.gdshader")
const NATIVE_CLASS := "NemsisUmbraAbyssalMaw"
const REQUIRED_METHODS := [
	"sample_charge", "sample_motes", "sample_floor", "sample_surge", "sample_jaws",
	"sample_maw_motes", "sample_impact_arcs", "sample_rays", "sample_lights",
]
const CHARGE_ARCS := 3
const CHARGE_POINTS := 24
const MOTE_COUNT := 12
const FLOOR_RINGS := 3
const RING_POINTS := 33
const SURGE_STRANDS := 2
const SURGE_POINTS := 25
const JAW_COUNT := 2
const JAW_POINTS := 13
const MAW_COUNT := 14
const IMPACT_ARCS := 3
const IMPACT_POINTS := 24
const RAY_COUNT := 18
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the band reaches a little past both ends of the surge.
const PAD := 12.0
const FIELD_HEIGHT := 60.0
const SURGE_TAIL := 0.18
const SHADOW := Color(0.62, 0.3, 0.9)
const LILAC := Color(0.83, 0.62, 1.0)
const DEEP := Color(0.5, 0.2, 0.78)
const MAW_SATURATION := 0.45

var _native: RefCounted
var _unit := 1.0
var _home := Vector2.ZERO
var _feet := Vector2.ZERO
var _target := Vector2.ZERO
var _angle := 0.0
var _distance := MIN_DISTANCE
var _pre_contact := false
var _mouth_root: Node2D
var _floor_root: Node2D
var _contact_root: Node2D
var _field: ColorRect
var _charge_layer: Node2D
var _mote_layer: Node2D
var _surge_layer: Node2D
var _jaw_layer: Node2D
var _maw_layer: Node2D
var _floor_layer: Node2D
var _impact_layer: Node2D
var _ray_layer: Node2D
var _charge := PackedFloat32Array()
var _motes := PackedFloat32Array()
var _floor := PackedFloat32Array()
var _surge := PackedFloat32Array()
var _jaws := PackedFloat32Array()
var _maw := PackedFloat32Array()
var _impact := PackedFloat32Array()
var _rays := PackedFloat32Array()
var _lights := PackedFloat32Array()


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Umbra Abyssal Maw requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Umbra Abyssal Maw native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_floor_root = Node2D.new()
	_floor_root.name = "UmbraFloor"
	add_child(_floor_root)
	_floor_layer = _make_layer("UmbraFloorRings", _floor_root, _draw_floor)
	_mouth_root = Node2D.new()
	_mouth_root.name = "UmbraMouth"
	add_child(_mouth_root)
	_field = ColorRect.new()
	_field.name = "UmbraSurgeField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = SurgeShader
	_field.material = field_material
	_mouth_root.add_child(_field)
	# Draw order in mouth space, back to front: motes, charge, surge, jaws, maw motes.
	_mote_layer = _make_layer("UmbraMotes", _mouth_root, _draw_motes)
	_charge_layer = _make_layer("UmbraCoil", _mouth_root, _draw_charge)
	_surge_layer = _make_layer("UmbraSurge", _mouth_root, _draw_surge)
	_jaw_layer = _make_layer("UmbraJaws", _mouth_root, _draw_jaws)
	_maw_layer = _make_layer("UmbraMawMotes", _mouth_root, _draw_maw)
	_contact_root = Node2D.new()
	_contact_root.name = "UmbraContact"
	add_child(_contact_root)
	_impact_layer = _make_layer("UmbraImpactArcs", _contact_root, _draw_impact_arcs)
	_ray_layer = _make_layer("UmbraRays", _contact_root, _draw_rays)
	return true


## Sample every layer at the given clip time. `home` is the torso socket (mouth), `target`
## is the contact point, and `feet` is the attacker's ground point for the floor. All are in
## the VFX canvas (AttackVFX passes them through to_local).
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
	_update_punch(seconds, timing)
	_redraw_layers()


## Violet lights for battle lighting: the mouth while it gathers, the surge head, and the
## contact flash. Mouth-space lights are rotated to the attack direction here.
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
	var sustain := float(spec.get("sustain_end", impact))
	var end := float(spec.get("frames", -1.0))
	if fps <= 0.0 or release < 1.0:
		return {}
	if impact <= release + 0.5 or sustain < impact or end <= impact + 0.5:
		return {}
	return {"fps": fps, "release": release, "impact": impact, "sustain_end": sustain, "end": end}


func _sample_layers(frame: float, timing: Dictionary) -> bool:
	var fps: float = timing["fps"]
	var release: float = timing["release"]
	var impact: float = timing["impact"]
	var sustain: float = timing["sustain_end"]
	var end: float = timing["end"]
	var d := _distance
	_charge = _native.call("sample_charge", frame, fps, release, impact, sustain, end, d)
	_motes = _native.call("sample_motes", frame, fps, release, impact, sustain, end, d)
	_floor = _native.call("sample_floor", frame, fps, release, impact, sustain, end, d)
	_surge = _native.call("sample_surge", frame, fps, release, impact, sustain, end, d)
	_jaws = _native.call("sample_jaws", frame, fps, release, impact, sustain, end, d)
	_maw = _native.call("sample_maw_motes", frame, fps, release, impact, sustain, end, d)
	_impact = _native.call("sample_impact_arcs", frame, fps, release, impact, sustain, end, d)
	_rays = _native.call("sample_rays", frame, fps, release, impact, sustain, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, sustain, end, d)
	return _charge.size() == CHARGE_ARCS * CHARGE_POINTS * 4 \
		and _motes.size() == MOTE_COUNT * 5 \
		and _floor.size() == FLOOR_RINGS * RING_POINTS * 4 \
		and _surge.size() == SURGE_STRANDS * SURGE_POINTS * 4 \
		and _jaws.size() == JAW_COUNT * JAW_POINTS * 4 \
		and _maw.size() == MAW_COUNT * 5 \
		and _impact.size() == IMPACT_ARCS * IMPACT_POINTS * 4 \
		and _rays.size() == RAY_COUNT * 5 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_punch(seconds: float, timing: Dictionary) -> void:
	_mouth_root.position = _home
	_mouth_root.rotation = _angle
	_floor_root.position = _feet
	_contact_root.position = _target
	var release_t: float = float(timing["release"]) / float(timing["fps"])
	var impact_t: float = float(timing["impact"]) / float(timing["fps"])
	var until: float = float(timing["sustain_end"]) / float(timing["fps"])
	var reach := clampf((seconds - release_t) / maxf(impact_t - release_t, 0.001), 0.0, 1.0)
	var fade := 0.0
	if seconds >= release_t:
		fade = clampf((until + SURGE_TAIL - seconds) / SURGE_TAIL, 0.0, 1.0)
	var span := _distance + PAD * 2.0
	var height := FIELD_HEIGHT * _unit
	_field.position = Vector2(-PAD * _unit, -height * 0.5)
	_field.size = Vector2(span * _unit, height)
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("intensity", fade * clampf((seconds - release_t) * 6.0, 0.0, 1.0))
	mat.set_shader_parameter("time_seconds", seconds)
	mat.set_shader_parameter("start_fraction", PAD / span)
	mat.set_shader_parameter("head_fraction", (PAD + _distance * reach) / span)


func _redraw_layers() -> void:
	_floor_layer.queue_redraw()
	_mote_layer.queue_redraw()
	_charge_layer.queue_redraw()
	_surge_layer.queue_redraw()
	_jaw_layer.queue_redraw()
	_maw_layer.queue_redraw()
	_impact_layer.queue_redraw()
	_ray_layer.queue_redraw()


func _make_layer(layer_name: String, parent: Node, draw_callback: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.name = layer_name
	parent.add_child(layer)
	if draw_callback.is_valid():
		layer.draw.connect(draw_callback)
	return layer


# Draw one open polyline from a point packet (x, y, width, alpha).
func _strand(canvas: Node2D, data: PackedFloat32Array, offset: int, count: int, tint: Color, width_scale: float) -> void:
	if count < 2 or data.size() < offset + count * 4:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var width := 0.0
	for i in range(count):
		var k := offset + i * 4
		points.append(Vector2(data[k], data[k + 1]) * _unit)
		colors.append(Color(tint.r, tint.g, tint.b, clampf(data[k + 3], 0.0, 1.0)))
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


func _draw_floor() -> void:
	for r in range(FLOOR_RINGS):
		_ring(_floor_layer, _floor, r * RING_POINTS * 4, RING_POINTS, SHADOW, 1.0)


func _draw_motes() -> void:
	for i in range(MOTE_COUNT):
		var k := i * 5
		var alpha := _motes[k + 4]
		var length := _motes[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var base := Vector2(_motes[k], _motes[k + 1]) * _unit
		var dir := Vector2.from_angle(_motes[k + 2])
		_mote_layer.draw_line(base, base + dir * length, Color(LILAC.r, LILAC.g, LILAC.b, alpha), maxf(1.6 * _unit, 1.0))


func _draw_charge() -> void:
	for a in range(CHARGE_ARCS):
		var tint := DEEP.lerp(LILAC, float(a) / float(CHARGE_ARCS))
		_strand(_charge_layer, _charge, a * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.0)


func _draw_surge() -> void:
	for k in range(SURGE_STRANDS):
		_strand(_surge_layer, _surge, k * SURGE_POINTS * 4, SURGE_POINTS, SHADOW, 1.0)


func _draw_jaws() -> void:
	for k in range(JAW_COUNT):
		_strand(_jaw_layer, _jaws, k * JAW_POINTS * 4, JAW_POINTS, LILAC, 1.0)


func _draw_maw() -> void:
	for i in range(MAW_COUNT):
		_draw_diamond(_maw_layer, _maw, i * 5, MAW_SATURATION)


func _draw_impact_arcs() -> void:
	for a in range(IMPACT_ARCS):
		_strand(_impact_layer, _impact, a * IMPACT_POINTS * 4, IMPACT_POINTS, LILAC, 1.0)


func _draw_rays() -> void:
	for i in range(RAY_COUNT):
		_draw_diamond(_ray_layer, _rays, i * 5, MAW_SATURATION)


# Draw one diamond from a particle packet (x, y, alpha, size, hue), oriented along its radius.
func _draw_diamond(canvas: Node2D, data: PackedFloat32Array, k: int, saturation: float) -> void:
	if data.size() < k + 5:
		return
	var alpha := data[k + 2]
	if alpha <= 0.01:
		return
	var centre := Vector2(data[k], data[k + 1]) * _unit
	var along := Vector2.from_angle(centre.angle()) * maxf(data[k + 3] * _unit, 0.8)
	var across := along.orthogonal() * 0.33
	var hued := Color.from_hsv(fposmod(data[k + 4], 1.0), saturation, 1.0, clampf(alpha, 0.0, 1.0))
	canvas.draw_colored_polygon(PackedVector2Array([centre + along, centre + across, centre - along, centre - across]), hued)
