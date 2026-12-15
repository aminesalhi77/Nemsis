extends Node2D
## Dedicated Aqua / attack_aqua Tidal Surge presentation (PL5).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The orb gathers charge, then a torrent leaves the orb and travels toward the
## target. The surge space is rotated to face the target, so a torrent aimed
## high, low or across the field reads correctly. The floor ripples stay under the
## Aqua's feet, and the splash and impact rings stay at the contact point, unrotated.
## The native library samples every layer from the authored clip, so replaying or
## scrubbing the attack gives the same frame.
##
## Coordinate spaces match aqua_tidal_surge.h: surge space has its origin at the
## orb socket, +x toward the target. Floor space is at the Aqua's feet. Contact space
## is at the target.

const SurgeShader: Shader = preload("res://Assets/VFX/Shaders/AquaTidalSurge.gdshader")
const NATIVE_CLASS := "NemsisAquaTidalSurge"
const REQUIRED_METHODS := [
	"sample_charge", "sample_orbit", "sample_body", "sample_crests", "sample_foam",
	"sample_droplets", "sample_bubbles", "sample_ripples", "sample_splash",
	"sample_rings", "sample_lights",
]
const CHARGE_RINGS := 3
const CHARGE_POINTS := 24
const ORBIT_COUNT := 8
const BODY_COLUMNS := 25
const CREST_LINES := 3
const CREST_POINTS := 13
const FOAM_COUNT := 24
const DROPLET_COUNT := 16
const BUBBLE_COUNT := 14
const RIPPLE_RINGS := 3
const RIPPLE_POINTS := 33
const SPLASH_COUNT := 22
const IMPACT_RINGS := 2
const IMPACT_POINTS := 32
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the glow reaches a little past both ends of the torrent.
const PAD := 14.0
const FIELD_HEIGHT := 60.0
const CORE := Color(0.62, 0.95, 1.0)
const DEEP := Color(0.1, 0.46, 0.7)
const FOAM_TINT := Color(0.9, 1.0, 1.0)
const RIPPLE_TINT := Color(0.5, 0.88, 1.0)
const SPRAY_SATURATION := 0.35
const PARTICLE_SATURATION := 0.45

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
var _surge: Node2D
var _field: ColorRect
var _floor: Node2D
var _contact: Node2D
var _body_layer: Node2D
var _crest_layer: Node2D
var _foam_layer: Node2D
var _droplet_layer: Node2D
var _bubble_layer: Node2D
var _orbit_layer: Node2D
var _charge_layer: Node2D
var _ripple_layer: Node2D
var _ring_layer: Node2D
var _splash_layer: Node2D
var _charge := PackedFloat32Array()
var _orbit := PackedFloat32Array()
var _body := PackedFloat32Array()
var _crests := PackedFloat32Array()
var _foam := PackedFloat32Array()
var _droplets := PackedFloat32Array()
var _bubbles := PackedFloat32Array()
var _ripples := PackedFloat32Array()
var _splash := PackedFloat32Array()
var _rings := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Aqua Tidal Surge requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Aqua Tidal Surge native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_surge = Node2D.new()
	_surge.name = "AquaSurge"
	add_child(_surge)
	_field = ColorRect.new()
	_field.name = "AquaSurgeField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = SurgeShader
	_field.material = field_material
	_surge.add_child(_field)
	# Draw order, back to front: body, crests, foam, droplets, bubbles, motes, charge.
	_body_layer = _make_layer("AquaBody", _surge, _draw_body)
	_crest_layer = _make_layer("AquaCrests", _surge, _draw_crests)
	_foam_layer = _make_layer("AquaFoam", _surge, _draw_foam)
	_droplet_layer = _make_layer("AquaDroplets", _surge, _draw_droplets)
	_bubble_layer = _make_layer("AquaBubbles", _surge, _draw_bubbles)
	_orbit_layer = _make_layer("AquaOrbit", _surge, _draw_orbit)
	_charge_layer = _make_layer("AquaCharge", _surge, _draw_charge)
	_floor = Node2D.new()
	_floor.name = "AquaFloor"
	add_child(_floor)
	_ripple_layer = _make_layer("AquaRipples", _floor, _draw_ripples)
	_contact = Node2D.new()
	_contact.name = "AquaContact"
	add_child(_contact)
	_ring_layer = _make_layer("AquaRings", _contact, _draw_rings)
	_splash_layer = _make_layer("AquaSplash", _contact, _draw_splash)
	return true


## Sample every layer at the given clip time. Home and target are in the same VFX
## canvas as the composer's commands (AttackVFX passes them through to_local).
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
	_update_surge(seconds, timing, frame)
	_redraw_layers()


## Warm-to-cool lights for battle lighting: the torrent front, the contact flash and a
## soft pool mid-body. Surge-space lights are rotated to the target direction here.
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
		var colour := Color.from_hsv(fposmod(_lights[k + 4], 1.0), 0.45, 1.0, clampf(strength, 0.0, 1.0))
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
	_orbit = _native.call("sample_orbit", frame, fps, release, impact, end, d)
	_body = _native.call("sample_body", frame, fps, release, impact, end, d)
	_crests = _native.call("sample_crests", frame, fps, release, impact, end, d)
	_foam = _native.call("sample_foam", frame, fps, release, impact, end, d)
	_droplets = _native.call("sample_droplets", frame, fps, release, impact, end, d)
	_bubbles = _native.call("sample_bubbles", frame, fps, release, impact, end, d)
	_ripples = _native.call("sample_ripples", frame, fps, release, impact, end, d)
	_splash = _native.call("sample_splash", frame, fps, release, impact, end, d)
	_rings = _native.call("sample_rings", frame, fps, release, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, end, d)
	return _charge.size() == CHARGE_RINGS * CHARGE_POINTS * 4 \
		and _orbit.size() == ORBIT_COUNT * 5 \
		and _body.size() == 2 * BODY_COLUMNS * 4 \
		and _crests.size() == CREST_LINES * CREST_POINTS * 4 \
		and _foam.size() == FOAM_COUNT * 5 \
		and _droplets.size() == DROPLET_COUNT * 5 \
		and _bubbles.size() == BUBBLE_COUNT * 5 \
		and _ripples.size() == RIPPLE_RINGS * RIPPLE_POINTS * 4 \
		and _splash.size() == SPLASH_COUNT * 5 \
		and _rings.size() == IMPACT_RINGS * IMPACT_POINTS * 4 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_surge(seconds: float, timing: Dictionary, frame: float) -> void:
	_surge.position = _home
	_surge.rotation = _angle
	_floor.position = _feet
	_contact.position = _target
	var span_frames := maxf(float(timing["impact"]) - float(timing["release"]), 0.001)
	var progress := clampf((frame - float(timing["release"])) / span_frames, 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	# The glow ramps in with the torrent and dissolves by the clip end.
	_intensity = clampf(minf(progress * 3.0, 1.0) * (1.0 - dissolve), 0.0, 1.0)
	var span := _distance + PAD * 2.0
	var height := FIELD_HEIGHT * _unit
	_field.position = Vector2(-PAD * _unit, -height * 0.5)
	_field.size = Vector2(span * _unit, height)
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("intensity", _intensity)
	mat.set_shader_parameter("time_seconds", seconds)
	mat.set_shader_parameter("start_fraction", PAD / span)
	mat.set_shader_parameter("front_fraction", (PAD + _distance * progress) / span)


func _redraw_layers() -> void:
	_body_layer.queue_redraw()
	_crest_layer.queue_redraw()
	_foam_layer.queue_redraw()
	_droplet_layer.queue_redraw()
	_bubble_layer.queue_redraw()
	_orbit_layer.queue_redraw()
	_charge_layer.queue_redraw()
	_ripple_layer.queue_redraw()
	_ring_layer.queue_redraw()
	_splash_layer.queue_redraw()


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


func _draw_body() -> void:
	if _body.size() < 2 * BODY_COLUMNS * 4:
		return
	# Filled band between the upper edge (points 0..C-1) and the lower edge (C..2C-1).
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(BODY_COLUMNS):
		var k := i * 4
		points.append(Vector2(_body[k], _body[k + 1]) * _unit)
		colors.append(Color(DEEP.r, DEEP.g, DEEP.b, clampf(_body[k + 3] * 0.6, 0.0, 1.0)))
	for i in range(BODY_COLUMNS - 1, -1, -1):
		var k := (BODY_COLUMNS + i) * 4
		points.append(Vector2(_body[k], _body[k + 1]) * _unit)
		colors.append(Color(DEEP.r, DEEP.g, DEEP.b, clampf(_body[k + 3] * 0.6, 0.0, 1.0)))
	_body_layer.draw_polygon(points, colors)
	# Bright crest lines along each edge of the band.
	_strand(_body_layer, _body, 0, BODY_COLUMNS, CORE, 1.0, 1.0)
	_strand(_body_layer, _body, BODY_COLUMNS * 4, BODY_COLUMNS, CORE, 0.8, 0.9)


func _draw_crests() -> void:
	for l in range(CREST_LINES):
		_strand(_crest_layer, _crests, l * CREST_POINTS * 4, CREST_POINTS, FOAM_TINT, 1.0, 1.0)


func _draw_foam() -> void:
	var step := 2 if _mobile else 1
	for i in range(0, FOAM_COUNT, step):
		_draw_mote(_foam_layer, _foam, i * 5, FOAM_TINT, 0.0)


func _draw_droplets() -> void:
	for i in range(DROPLET_COUNT):
		var k := i * 5
		var alpha := _droplets[k + 4]
		var length := _droplets[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var base := Vector2(_droplets[k], _droplets[k + 1]) * _unit
		var dir := Vector2.from_angle(_droplets[k + 2])
		_droplet_layer.draw_line(base, base + dir * length, Color(CORE.r, CORE.g, CORE.b, alpha), maxf(1.4 * _unit, 1.0))


func _draw_bubbles() -> void:
	var step := 2 if _mobile else 1
	for i in range(0, BUBBLE_COUNT, step):
		_draw_mote(_bubble_layer, _bubbles, i * 5, CORE, 0.6)


func _draw_orbit() -> void:
	for i in range(ORBIT_COUNT):
		_draw_mote(_orbit_layer, _orbit, i * 5, CORE, 0.0)


func _draw_charge() -> void:
	for r in range(CHARGE_RINGS):
		var tint := CORE.lerp(FOAM_TINT, float(r) / float(CHARGE_RINGS))
		_strand(_charge_layer, _charge, r * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.2, 1.0)


func _draw_ripples() -> void:
	for r in range(RIPPLE_RINGS):
		_ring(_ripple_layer, _ripples, r * RIPPLE_POINTS * 4, RIPPLE_POINTS, RIPPLE_TINT, 1.0)


func _draw_rings() -> void:
	for r in range(IMPACT_RINGS):
		_ring(_ring_layer, _rings, r * IMPACT_POINTS * 4, IMPACT_POINTS, CORE, 1.1)


func _draw_splash() -> void:
	for i in range(SPLASH_COUNT):
		var k := i * 5
		var alpha := _splash[k + 4]
		var length := _splash[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var base := Vector2(_splash[k], _splash[k + 1]) * _unit
		var dir := Vector2.from_angle(_splash[k + 2])
		_splash_layer.draw_line(base, base + dir * length, Color(FOAM_TINT.r, FOAM_TINT.g, FOAM_TINT.b, alpha), maxf(1.6 * _unit, 1.0))


# Draw one soft mote from a particle packet (x, y, alpha, size, hue). The hue is
# blended toward the base tint by `hue_mix` when the native hue is not used.
func _draw_mote(canvas: Node2D, data: PackedFloat32Array, k: int, base: Color, hue_mix: float) -> void:
	if data.size() < k + 5:
		return
	var alpha := data[k + 2]
	if alpha <= 0.01:
		return
	var radius := maxf(data[k + 3] * _unit, 0.6)
	var hued := Color.from_hsv(fposmod(data[k + 4], 1.0), PARTICLE_SATURATION, 1.0, clampf(alpha, 0.0, 1.0))
	var colour := base.lerp(hued, hue_mix)
	colour.a = clampf(alpha, 0.0, 1.0)
	canvas.draw_circle(Vector2(data[k], data[k + 1]) * _unit, radius, colour)
