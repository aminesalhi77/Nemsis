extends Node2D
## Dedicated Mecha / attack_mecha Reactor Breaker presentation (PL8).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The fist gathers reactor charge with crawling lightning. At travel start a launch ring
## opens and a cyan trail runs back from the fist. The punch lands on the target at impact,
## with heptagon contact rings, diamonds, impact arcs and sparks. Fist space is moved to the
## socket every frame. Contact space is rotated to the punch direction.
## The native library samples every layer from the authored clip, so replaying or
## scrubbing the attack gives the same frame.

const ShockShader: Shader = preload("res://Assets/VFX/Shaders/MechaReactorBreaker.gdshader")
const NATIVE_CLASS := "NemsisMechaReactorBreaker"
const REQUIRED_METHODS := [
	"sample_charge", "sample_bolts", "sample_rings", "sample_trail", "sample_drive",
	"sample_contact_rings", "sample_diamonds", "sample_impact_arcs", "sample_sparks", "sample_lights",
]
const CHARGE_ARCS := 3
const CHARGE_POINTS := 24
const BOLT_COUNT := 8
const BOLT_POINTS := 6
const RING_COUNT := 3
const RING_POINTS := 33
const TRAIL_COUNT := 12
const DRIVE_ARCS := 3
const DRIVE_POINTS := 24
const CONTACT_RINGS := 3
const CONTACT_POINTS := 7
const DIAMOND_COUNT := 16
const IMPACT_ARCS := 3
const IMPACT_POINTS := 24
const SPARK_COUNT := 20
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the glow reaches a little past both ends of the punch.
const PAD := 12.0
const FIELD_HEIGHT := 56.0
const CORE := Color(0.85, 1.0, 1.0)
const CYAN := Color(0.4, 0.92, 1.0)
const DEEP := Color(0.25, 0.85, 1.0)
const SPARK := Color(0.82, 1.0, 1.0)
const DIAMOND_SATURATION := 0.3

var _native: RefCounted
var _unit := 1.0
# True before the authored contact frame. Pre-contact lights carry the "windup" tag.
var _pre_contact := false
var _home := Vector2.ZERO
var _target := Vector2.ZERO
var _angle := 0.0
# Home anchor for the launch ring. It stays on the ground while the fist moves.
var _launch := Vector2.ZERO
var _distance := MIN_DISTANCE
var _launch_root: Node2D
var _fist_root: Node2D
var _field: ColorRect
var _contact: Node2D
var _charge_layer: Node2D
var _bolt_layer: Node2D
var _ring_layer: Node2D
var _trail_layer: Node2D
var _drive_layer: Node2D
var _contact_ring_layer: Node2D
var _diamond_layer: Node2D
var _impact_arc_layer: Node2D
var _spark_layer: Node2D
var _charge := PackedFloat32Array()
var _bolts := PackedFloat32Array()
var _rings := PackedFloat32Array()
var _trail := PackedFloat32Array()
var _drive := PackedFloat32Array()
var _contact_rings := PackedFloat32Array()
var _diamonds := PackedFloat32Array()
var _impact_arcs := PackedFloat32Array()
var _sparks := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Mecha Reactor Breaker requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Mecha Reactor Breaker native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_launch_root = Node2D.new()
	_launch_root.name = "MechaLaunch"
	add_child(_launch_root)
	_fist_root = Node2D.new()
	_fist_root.name = "MechaFist"
	add_child(_fist_root)
	_field = ColorRect.new()
	_field.name = "MechaShockField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = ShockShader
	_field.material = field_material
	_fist_root.add_child(_field)
	# The launch ring is drawn at the home anchor. The fist layers follow the punch.
	_ring_layer = _make_layer("MechaLaunchRings", _launch_root, _draw_rings)
	# Draw order in fist space, back to front: trail, drive arcs, charge, bolts.
	_trail_layer = _make_layer("MechaTrail", _fist_root, _draw_trail)
	_drive_layer = _make_layer("MechaDrive", _fist_root, _draw_drive)
	_charge_layer = _make_layer("MechaCoil", _fist_root, _draw_charge)
	_bolt_layer = _make_layer("MechaBolts", _fist_root, _draw_bolts)
	_contact = Node2D.new()
	_contact.name = "MechaContact"
	add_child(_contact)
	_contact_ring_layer = _make_layer("MechaContactRings", _contact, _draw_contact_rings)
	_impact_arc_layer = _make_layer("MechaImpactArcs", _contact, _draw_impact_arcs)
	_diamond_layer = _make_layer("MechaDiamonds", _contact, _draw_diamonds)
	_spark_layer = _make_layer("MechaSparks", _contact, _draw_sparks)
	return true


## Sample every layer at the given clip time. `home` is the fist socket, `target` is the
## contact point, and `launch` is the home anchor for the launch ring. All are in the VFX
## canvas (AttackVFX passes them through to_local).
func sample(seconds: float, spec: Dictionary, home: Vector2, target: Vector2, launch: Vector2, unit: float, enabled: bool) -> void:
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
	_launch = launch
	_target = target
	_angle = delta.angle() if delta.length() > 0.001 else 0.0
	_distance = clampf(delta.length() / _unit, MIN_DISTANCE, MAX_DISTANCE)
	var frame := seconds * float(timing["fps"])
	_pre_contact = seconds < float(timing["impact"]) / float(timing["fps"])
	if not _sample_layers(frame, timing):
		hide()
		return
	show()
	_update_punch(seconds, timing, frame)
	_redraw_layers()


## Warm-cyan lights for battle lighting: the fist charge, the trail glow at the fist, and the
## contact flash. Fist-space lights are rotated to the target here.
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
		var colour := Color.from_hsv(fposmod(_lights[k + 4], 1.0), 0.4, 1.0, clampf(strength, 0.0, 1.0))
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
	var launch := float(spec.get("travel_start", -1.0))
	var trail_start := float(spec.get("trail_start", -1.0))
	var trail_end := float(spec.get("trail_end", -1.0))
	var impact := float(spec.get("impact", -1.0))
	var end := float(spec.get("frames", -1.0))
	if fps <= 0.0 or launch < 1.0 or trail_start < 0.0 or trail_end <= trail_start:
		return {}
	if impact <= launch + 0.5 or end <= impact + 0.5:
		return {}
	return {"fps": fps, "launch": launch, "trail_start": trail_start, "trail_end": trail_end, "impact": impact, "end": end}


func _sample_layers(frame: float, timing: Dictionary) -> bool:
	var fps: float = timing["fps"]
	var launch: float = timing["launch"]
	var trail_start: float = timing["trail_start"]
	var trail_end: float = timing["trail_end"]
	var impact: float = timing["impact"]
	var end: float = timing["end"]
	var d := _distance
	_charge = _native.call("sample_charge", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_bolts = _native.call("sample_bolts", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_rings = _native.call("sample_rings", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_trail = _native.call("sample_trail", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_drive = _native.call("sample_drive", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_contact_rings = _native.call("sample_contact_rings", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_diamonds = _native.call("sample_diamonds", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_impact_arcs = _native.call("sample_impact_arcs", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_sparks = _native.call("sample_sparks", frame, fps, launch, trail_start, trail_end, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, launch, trail_start, trail_end, impact, end, d)
	return _charge.size() == CHARGE_ARCS * CHARGE_POINTS * 4 \
		and _bolts.size() == BOLT_COUNT * BOLT_POINTS * 4 \
		and _rings.size() == RING_COUNT * RING_POINTS * 4 \
		and _trail.size() == TRAIL_COUNT * 5 \
		and _drive.size() == DRIVE_ARCS * DRIVE_POINTS * 4 \
		and _contact_rings.size() == CONTACT_RINGS * CONTACT_POINTS * 4 \
		and _diamonds.size() == DIAMOND_COUNT * 5 \
		and _impact_arcs.size() == IMPACT_ARCS * IMPACT_POINTS * 4 \
		and _sparks.size() == SPARK_COUNT * 5 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_punch(seconds: float, timing: Dictionary, frame: float) -> void:
	_launch_root.position = _launch
	_fist_root.position = _home
	_fist_root.rotation = _angle
	_contact.position = _target
	_contact.rotation = _angle
	var span_frames := maxf(float(timing["impact"]) - float(timing["launch"]), 0.001)
	var progress := clampf((frame - float(timing["launch"])) / span_frames, 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	# The shock ramps in as the punch leaves, and dissolves by the clip end.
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
	_trail_layer.queue_redraw()
	_drive_layer.queue_redraw()
	_ring_layer.queue_redraw()
	_charge_layer.queue_redraw()
	_bolt_layer.queue_redraw()
	_contact_ring_layer.queue_redraw()
	_impact_arc_layer.queue_redraw()
	_diamond_layer.queue_redraw()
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


func _draw_trail() -> void:
	for i in range(TRAIL_COUNT):
		var k := i * 5
		var alpha := _trail[k + 4]
		var length := _trail[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var base := Vector2(_trail[k], _trail[k + 1]) * _unit
		var dir := Vector2.from_angle(_trail[k + 2])
		_trail_layer.draw_line(base, base + dir * length, Color(DEEP.r, DEEP.g, DEEP.b, alpha), maxf(1.6 * _unit, 1.0))


func _draw_drive() -> void:
	for a in range(DRIVE_ARCS):
		_strand(_drive_layer, _drive, a * DRIVE_POINTS * 4, DRIVE_POINTS, CYAN, 1.0, 1.0)


func _draw_rings() -> void:
	for r in range(RING_COUNT):
		_ring(_ring_layer, _rings, r * RING_POINTS * 4, RING_POINTS, DEEP, 1.0)


func _draw_charge() -> void:
	for a in range(CHARGE_ARCS):
		var tint := DEEP.lerp(CORE, float(a) / float(CHARGE_ARCS))
		_strand(_charge_layer, _charge, a * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.2, 1.0)


func _draw_bolts() -> void:
	for b in range(BOLT_COUNT):
		_strand(_bolt_layer, _bolts, b * BOLT_POINTS * 4, BOLT_POINTS, SPARK, 0.6, 1.0)


func _draw_contact_rings() -> void:
	for r in range(CONTACT_RINGS):
		_strand(_contact_ring_layer, _contact_rings, r * CONTACT_POINTS * 4, CONTACT_POINTS, CYAN, 1.1, 1.0)


func _draw_impact_arcs() -> void:
	for a in range(IMPACT_ARCS):
		_strand(_impact_arc_layer, _impact_arcs, a * IMPACT_POINTS * 4, IMPACT_POINTS, CORE, 1.1, 1.0)


func _draw_diamonds() -> void:
	for i in range(DIAMOND_COUNT):
		_draw_diamond(_diamond_layer, _diamonds, i * 5)


func _draw_sparks() -> void:
	for i in range(SPARK_COUNT):
		var k := i * 5
		var alpha := _sparks[k + 4]
		var length := _sparks[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var base := Vector2(_sparks[k], _sparks[k + 1]) * _unit
		var dir := Vector2.from_angle(_sparks[k + 2])
		_spark_layer.draw_line(base, base + dir * length, Color(SPARK.r, SPARK.g, SPARK.b, alpha), maxf(1.6 * _unit, 1.0))


# Draw one diamond from a particle packet (x, y, alpha, size, hue), oriented along its radius.
func _draw_diamond(canvas: Node2D, data: PackedFloat32Array, k: int) -> void:
	if data.size() < k + 5:
		return
	var alpha := data[k + 2]
	if alpha <= 0.01:
		return
	var centre := Vector2(data[k], data[k + 1]) * _unit
	var along := Vector2.from_angle(centre.angle()) * maxf(data[k + 3] * _unit, 0.8)
	var across := along.orthogonal() * 0.33
	var hued := Color.from_hsv(fposmod(data[k + 4], 1.0), DIAMOND_SATURATION, 1.0, clampf(alpha, 0.0, 1.0))
	canvas.draw_colored_polygon(PackedVector2Array([centre + along, centre + across, centre - along, centre - across]), hued)
