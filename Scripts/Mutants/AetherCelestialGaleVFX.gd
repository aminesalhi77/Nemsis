extends Node2D
## Dedicated Aether / attack_aether Celestial Gale presentation (PL7).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The torso gathers a pale charge, then a celestial gale of wind ribbons leaves the chest
## and sweeps toward the target. Gale space is rotated to face the target, so a gale aimed
## high, low or across the field reads correctly. The floor halo stays under the Aether's
## feet, and the impact arcs and contact burst stay at the contact point, unrotated.
## The native library samples every layer from the authored clip, so replaying or
## scrubbing the attack gives the same frame.
##
## Coordinate spaces match aether_celestial_gale.h: gale space has its origin at the torso
## socket, +x toward the target. Floor space is at the Aether's feet. Contact space is at
## the target.

const GaleShader: Shader = preload("res://Assets/VFX/Shaders/AetherCelestialGale.gdshader")
const NATIVE_CLASS := "NemsisAetherCelestialGale"
const REQUIRED_METHODS := [
	"sample_charge", "sample_motes", "sample_ribbons", "sample_stars", "sample_flares",
	"sample_launch", "sample_floor", "sample_arcs", "sample_burst", "sample_lights",
]
const CHARGE_ARCS := 3
const CHARGE_POINTS := 24
const MOTE_COUNT := 12
const RIBBON_COUNT := 3
const RIBBON_POINTS := 25
const STAR_COUNT := 14
const FLARE_COUNT := 18
const LAUNCH_COUNT := 12
const FLOOR_RINGS := 3
const FLOOR_POINTS := 33
const ARC_COUNT := 3
const ARC_POINTS := 32
const BURST_COUNT := 20
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the glow reaches a little past both ends of the gale.
const PAD := 14.0
const FIELD_HEIGHT := 72.0
const GALE := Color(0.72, 0.94, 1.0)
const CORE := Color(0.96, 1.0, 1.0)
const AZURE := Color(0.45, 0.78, 1.0)
const FLOOR_TINT := Color(0.74, 0.92, 1.0)
const STAR_SATURATION := 0.35
const MOTE_SATURATION := 0.5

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
var _seconds := 0.0
var _gale_root: Node2D
var _field: ColorRect
var _floor: Node2D
var _contact: Node2D
var _ribbon_layer: Node2D
var _flare_layer: Node2D
var _star_layer: Node2D
var _launch_layer: Node2D
var _mote_layer: Node2D
var _charge_layer: Node2D
var _floor_layer: Node2D
var _arc_layer: Node2D
var _burst_layer: Node2D
var _charge := PackedFloat32Array()
var _motes := PackedFloat32Array()
var _ribbons := PackedFloat32Array()
var _stars := PackedFloat32Array()
var _flares := PackedFloat32Array()
var _launch := PackedFloat32Array()
var _floor_rings := PackedFloat32Array()
var _arcs := PackedFloat32Array()
var _burst := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Aether Celestial Gale requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Aether Celestial Gale native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_gale_root = Node2D.new()
	_gale_root.name = "AetherGale"
	add_child(_gale_root)
	_field = ColorRect.new()
	_field.name = "AetherGaleField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = GaleShader
	_field.material = field_material
	_gale_root.add_child(_field)
	# Draw order in gale space, back to front: flares, ribbons, stars, launch, motes, coil.
	_flare_layer = _make_layer("AetherFlares", _gale_root, _draw_flares)
	_ribbon_layer = _make_layer("AetherRibbons", _gale_root, _draw_ribbons)
	_star_layer = _make_layer("AetherStars", _gale_root, _draw_stars)
	_launch_layer = _make_layer("AetherLaunch", _gale_root, _draw_launch)
	_mote_layer = _make_layer("AetherMotes", _gale_root, _draw_motes)
	_charge_layer = _make_layer("AetherCoil", _gale_root, _draw_charge)
	_floor = Node2D.new()
	_floor.name = "AetherFloor"
	add_child(_floor)
	_floor_layer = _make_layer("AetherFloorRings", _floor, _draw_floor)
	_contact = Node2D.new()
	_contact.name = "AetherContact"
	add_child(_contact)
	_arc_layer = _make_layer("AetherImpactArcs", _contact, _draw_arcs)
	_burst_layer = _make_layer("AetherBurst", _contact, _draw_burst)
	return true


## Sample every layer at the given clip time. The socket is the torso, the feet are the
## Aether's feet, and the target is the contact point. All are in the VFX canvas, as the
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
	_seconds = seconds
	_angle = delta.angle() if delta.length() > 0.001 else 0.0
	_distance = clampf(delta.length() / _unit, MIN_DISTANCE, MAX_DISTANCE)
	var frame := seconds * float(timing["fps"])
	_pre_contact = seconds < float(timing["impact"]) / float(timing["fps"])
	if not _sample_layers(frame, timing):
		hide()
		return
	show()
	_update_gale(seconds, timing, frame)
	_redraw_layers()


## Warm-white lights for battle lighting: the torso charge, the gale head while it flies,
## and the contact flash. Gale-space lights are rotated to the target here.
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
	_motes = _native.call("sample_motes", frame, fps, release, impact, end, d)
	_ribbons = _native.call("sample_ribbons", frame, fps, release, impact, end, d)
	_stars = _native.call("sample_stars", frame, fps, release, impact, end, d)
	_flares = _native.call("sample_flares", frame, fps, release, impact, end, d)
	_launch = _native.call("sample_launch", frame, fps, release, impact, end, d)
	_floor_rings = _native.call("sample_floor", frame, fps, release, impact, end, d)
	_arcs = _native.call("sample_arcs", frame, fps, release, impact, end, d)
	_burst = _native.call("sample_burst", frame, fps, release, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, end, d)
	return _charge.size() == CHARGE_ARCS * CHARGE_POINTS * 4 \
		and _motes.size() == MOTE_COUNT * 5 \
		and _ribbons.size() == RIBBON_COUNT * RIBBON_POINTS * 4 \
		and _stars.size() == STAR_COUNT * 5 \
		and _flares.size() == FLARE_COUNT * 5 \
		and _launch.size() == LAUNCH_COUNT * 5 \
		and _floor_rings.size() == FLOOR_RINGS * FLOOR_POINTS * 4 \
		and _arcs.size() == ARC_COUNT * ARC_POINTS * 4 \
		and _burst.size() == BURST_COUNT * 5 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_gale(seconds: float, timing: Dictionary, frame: float) -> void:
	_gale_root.position = _home
	_gale_root.rotation = _angle
	_floor.position = _feet
	_contact.position = _target
	var span_frames := maxf(float(timing["impact"]) - float(timing["release"]), 0.001)
	var progress := clampf((frame - float(timing["release"])) / span_frames, 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	# The band ramps in with the gale and dissolves by the clip end.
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
	_flare_layer.queue_redraw()
	_ribbon_layer.queue_redraw()
	_star_layer.queue_redraw()
	_launch_layer.queue_redraw()
	_mote_layer.queue_redraw()
	_charge_layer.queue_redraw()
	_floor_layer.queue_redraw()
	_arc_layer.queue_redraw()
	_burst_layer.queue_redraw()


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


# Draw a soft wind band from a centre line and a half-width per point (x, y, half_width,
# alpha). Each segment is a quad across the local normal, so the band tapers with its width.
func _ribbon(canvas: Node2D, data: PackedFloat32Array, offset: int, count: int, tint: Color, alpha_scale: float) -> void:
	if count < 3 or data.size() < offset + count * 4:
		return
	var centres := PackedVector2Array()
	var halves := PackedFloat32Array()
	var alphas := PackedFloat32Array()
	for i in range(count):
		var k := offset + i * 4
		centres.append(Vector2(data[k], data[k + 1]) * _unit)
		halves.append(data[k + 2] * _unit)
		alphas.append(clampf(data[k + 3] * alpha_scale, 0.0, 1.0))
	for i in range(count - 1):
		var step := centres[i + 1] - centres[i]
		if step.length() < 0.001:
			continue
		var normal := step.normalized().orthogonal()
		var a := centres[i] + normal * halves[i]
		var b := centres[i] - normal * halves[i]
		var c := centres[i + 1] + normal * halves[i + 1]
		var d := centres[i + 1] - normal * halves[i + 1]
		var alpha := (alphas[i] + alphas[i + 1]) * 0.5
		canvas.draw_colored_polygon(PackedVector2Array([a, c, d, b]), Color(tint.r, tint.g, tint.b, alpha))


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


func _draw_flares() -> void:
	var step := 2 if _mobile else 1
	for i in range(0, FLARE_COUNT, step):
		_draw_mote(_flare_layer, _flares, i * 5, GALE, 0.5, 0.7)


func _draw_ribbons() -> void:
	for r in range(RIBBON_COUNT):
		var offset := r * RIBBON_POINTS * 4
		_ribbon(_ribbon_layer, _ribbons, offset, RIBBON_POINTS, GALE, 1.0)
		# A thin bright crest rides the centre of each band.
		_strand(_ribbon_layer, _ribbons, offset, RIBBON_POINTS, CORE, 0.25, 0.9)


func _draw_stars() -> void:
	for i in range(STAR_COUNT):
		_draw_star(_star_layer, _stars, i * 5, i)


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
	for a in range(CHARGE_ARCS):
		var tint := AZURE.lerp(CORE, float(a) / float(CHARGE_ARCS))
		_strand(_charge_layer, _charge, a * CHARGE_POINTS * 4, CHARGE_POINTS, tint, 1.2, 1.0)


func _draw_floor() -> void:
	for r in range(FLOOR_RINGS):
		_ring(_floor_layer, _floor_rings, r * FLOOR_POINTS * 4, FLOOR_POINTS, FLOOR_TINT, 1.0)


func _draw_arcs() -> void:
	for a in range(ARC_COUNT):
		_strand(_arc_layer, _arcs, a * ARC_POINTS * 4, ARC_POINTS, CORE, 1.1, 1.0)


func _draw_burst() -> void:
	for i in range(BURST_COUNT):
		_draw_mote(_burst_layer, _burst, i * 5, CORE, 0.4, 0.5)


# Draw one four-point star from a particle packet (x, y, alpha, size, hue). It spins with the
# clock, so the stars shimmer as they drift.
func _draw_star(canvas: Node2D, data: PackedFloat32Array, k: int, seed_index: int) -> void:
	if data.size() < k + 5:
		return
	var alpha := data[k + 2]
	if alpha <= 0.01:
		return
	var centre := Vector2(data[k], data[k + 1]) * _unit
	var reach := maxf(data[k + 3] * _unit, 0.8)
	var spin := _seconds * 3.0 + float(seed_index)
	var along := Vector2.from_angle(spin) * reach
	var across := Vector2.from_angle(spin).orthogonal() * reach * 0.35
	var hued := Color.from_hsv(fposmod(data[k + 4], 1.0), STAR_SATURATION, 1.0, clampf(alpha, 0.0, 1.0))
	canvas.draw_colored_polygon(PackedVector2Array([centre + along, centre + across, centre - along, centre - across]), hued)


# Draw one soft mote from a particle packet (x, y, alpha, size, hue). The hue is
# blended toward the base tint by `hue_mix` when the native hue is not used.
func _draw_mote(canvas: Node2D, data: PackedFloat32Array, k: int, base: Color, hue_mix: float, saturation: float = 0.9) -> void:
	if data.size() < k + 5:
		return
	var alpha := data[k + 2]
	if alpha <= 0.01:
		return
	var radius := maxf(data[k + 3] * _unit, 0.6)
	var hued := Color.from_hsv(fposmod(data[k + 4], 1.0), saturation, 1.0, clampf(alpha, 0.0, 1.0))
	var colour := base.lerp(hued, hue_mix)
	colour.a = clampf(alpha, 0.0, 1.0)
	canvas.draw_circle(Vector2(data[k], data[k + 1]) * _unit, radius, colour)
