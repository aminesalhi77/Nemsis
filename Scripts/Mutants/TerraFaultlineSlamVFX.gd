extends Node2D
## Dedicated Terra / attack_terra Faultline Slam presentation (PL4).
## Cosmetic only: no hits, colliders, rewards, saves or damage.
##
## The ground wave runs horizontally from the Terra's home point toward the target.
## This node only mirrors (never rotates), so "up" stays up on screen for teeth,
## chunks and dust. The native library samples every layer from the authored clip,
## so replaying or scrubbing the attack gives the same frame.
##
## Coordinate spaces match terra_faultline_slam.h: wave space has its origin at the
## home point, +x toward the target, +y lateral. The wrapper scales x by the facing
## direction, so the same native output works for left and right attacks.

const FaultShader: Shader = preload("res://Assets/VFX/Shaders/TerraFaultlineSlam.gdshader")
const NATIVE_CLASS := "NemsisTerraFaultlineSlam"
const REQUIRED_METHODS := [
	"sample_fissures", "sample_ridge", "sample_chunks", "sample_teeth",
	"sample_dust", "sample_shock", "sample_lights",
]
const FISSURE_LINES := 6
const FISSURE_POINTS := 14
const RIDGE_POINTS := 16
const CHUNK_COUNT := 12
const TOOTH_COUNT := 14
const DUST_COUNT := 24
const SHOCK_RINGS := 2
const SHOCK_POINTS := 32
const LIGHT_COUNT := 3
const MAX_DISTANCE := 4900.0
const MIN_DISTANCE := 1.0
# Field padding in units, so the glow reaches a little past both ends of the wave.
const PAD := 14.0
const FIELD_HEIGHT := 40.0
const WARM := Color(1.0, 0.78, 0.46)
const RIFT := Color(0.12, 0.08, 0.06)
const ROCK := Color(0.62, 0.5, 0.34)
const SHOCK_TINT := Color(0.84, 0.68, 0.42)
const DUST_SATURATION := 0.3

var _native: RefCounted
var _mobile := false
var _unit := 1.0
# True before the authored contact frame. Pre-contact lights carry the "windup" tag.
var _pre_contact := false
var _home := Vector2.ZERO
var _direction := 1.0
var _distance := MIN_DISTANCE
var _wave: Node2D
var _field: ColorRect
var _fissures_layer: Node2D
var _shock_layer: Node2D
var _teeth_layer: Node2D
var _ridge_layer: Node2D
var _chunks_layer: Node2D
var _dust_layer: Node2D
var _fissures := PackedFloat32Array()
var _ridge := PackedFloat32Array()
var _chunks := PackedFloat32Array()
var _teeth := PackedFloat32Array()
var _dust := PackedFloat32Array()
var _shock := PackedFloat32Array()
var _lights := PackedFloat32Array()
var _intensity := 0.0


func initialize() -> bool:
	if not ClassDB.class_exists(NATIVE_CLASS) or not ClassDB.can_instantiate(NATIVE_CLASS):
		push_error("Terra Faultline Slam requires the updated native library. Rebuild and restart Godot.")
		return false
	for method: String in REQUIRED_METHODS:
		if not ClassDB.class_has_method(NATIVE_CLASS, method):
			push_error("Terra Faultline Slam native library is missing %s. Rebuild and restart Godot." % method)
			return false
	_native = ClassDB.instantiate(NATIVE_CLASS) as RefCounted
	if not is_instance_valid(_native):
		return false
	_mobile = OS.has_feature("mobile")
	_wave = Node2D.new()
	_wave.name = "TerraWave"
	add_child(_wave)
	_field = ColorRect.new()
	_field.name = "TerraWaveField"
	_field.color = Color(0.0, 0.0, 0.0, 0.0)
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var field_material := ShaderMaterial.new()
	field_material.shader = FaultShader
	_field.material = field_material
	_wave.add_child(_field)
	# Draw order, back to front: rifts, contact shock, teeth, the front ridge, chunks, dust.
	_fissures_layer = _make_layer("TerraFissures", _wave, _draw_fissures)
	_shock_layer = _make_layer("TerraShock", _wave, _draw_shock)
	_teeth_layer = _make_layer("TerraTeeth", _wave, _draw_teeth)
	_ridge_layer = _make_layer("TerraRidge", _wave, _draw_ridge)
	_chunks_layer = _make_layer("TerraChunks", _wave, _draw_chunks)
	_dust_layer = _make_layer("TerraDust", _wave, _draw_dust)
	return true


## Sample every layer at the given clip time. Home and target are in the same VFX
## canvas as the composer's commands (AttackVFX passes them through to_local).
func sample(seconds: float, spec: Dictionary, home: Vector2, target: Vector2, unit: float, enabled: bool) -> void:
	if not enabled or not is_instance_valid(_native) or not is_instance_valid(_field):
		hide()
		return
	var timing := _read_timing(spec)
	if timing.is_empty():
		hide()
		return
	var dx := target.x - home.x
	_direction = -1.0 if dx < 0.0 else 1.0
	_unit = clampf(unit, 0.2, 4.0)
	_home = home
	_distance = clampf(absf(dx) / _unit, MIN_DISTANCE, MAX_DISTANCE)
	var frame := seconds * float(timing["fps"])
	_pre_contact = seconds < float(timing["impact"]) / float(timing["fps"])
	if not _sample_layers(frame, timing):
		hide()
		return
	show()
	_update_wave(seconds, timing, frame)
	_redraw_layers()


## Warm lights for battle lighting: the ridge while it travels, the slam at contact,
## and a faint pool behind the front. Positions are in the same canvas as the
## composer's commands, and AttackDirector reads them through `environment_light`.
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
		var position := _home + Vector2(local.x * _direction, local.y)
		var diameter := _lights[k + 3] * _unit
		var colour := Color.from_hsv(fposmod(_lights[k + 4], 1.0), 0.5, 1.0, clampf(strength, 0.0, 1.0))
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
	_fissures = _native.call("sample_fissures", frame, fps, release, impact, end, d)
	_ridge = _native.call("sample_ridge", frame, fps, release, impact, end, d)
	_chunks = _native.call("sample_chunks", frame, fps, release, impact, end, d)
	_teeth = _native.call("sample_teeth", frame, fps, release, impact, end, d)
	_dust = _native.call("sample_dust", frame, fps, release, impact, end, d)
	_shock = _native.call("sample_shock", frame, fps, release, impact, end, d)
	_lights = _native.call("sample_lights", frame, fps, release, impact, end, d)
	return _fissures.size() == FISSURE_LINES * FISSURE_POINTS * 4 \
		and _ridge.size() == RIDGE_POINTS * 4 \
		and _chunks.size() == CHUNK_COUNT * 5 \
		and _teeth.size() == TOOTH_COUNT * 5 \
		and _dust.size() == DUST_COUNT * 5 \
		and _shock.size() == SHOCK_RINGS * SHOCK_POINTS * 4 \
		and _lights.size() == LIGHT_COUNT * 5


func _update_wave(seconds: float, timing: Dictionary, frame: float) -> void:
	_wave.position = _home
	_wave.scale = Vector2(_direction, 1.0)
	var span_frames := maxf(float(timing["impact"]) - float(timing["release"]), 0.001)
	var progress := clampf((frame - float(timing["release"])) / span_frames, 0.0, 1.0)
	var dissolve := clampf((frame - float(timing["impact"])) / maxf(float(timing["end"]) - float(timing["impact"]), 0.001), 0.0, 1.0)
	# The glow ramps in with the wave and dissolves by the clip end.
	_intensity = clampf(minf(progress * 3.0, 1.0) * (1.0 - dissolve), 0.0, 1.0)
	var span := _distance + PAD * 2.0
	var width := span * _unit
	var height := FIELD_HEIGHT * _unit
	_field.position = Vector2(-PAD * _unit, -height * 0.5)
	_field.size = Vector2(width, height)
	var mat := _field.material as ShaderMaterial
	mat.set_shader_parameter("intensity", _intensity)
	mat.set_shader_parameter("time_seconds", seconds)
	mat.set_shader_parameter("start_fraction", PAD / span)
	mat.set_shader_parameter("front_fraction", (PAD + _distance * progress) / span)


func _redraw_layers() -> void:
	_fissures_layer.queue_redraw()
	_shock_layer.queue_redraw()
	_teeth_layer.queue_redraw()
	_ridge_layer.queue_redraw()
	_chunks_layer.queue_redraw()
	_dust_layer.queue_redraw()


func _make_layer(layer_name: String, parent: Node, draw_callback: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.name = layer_name
	parent.add_child(layer)
	if draw_callback.is_valid():
		layer.draw.connect(draw_callback)
	return layer


# Draw one polyline strand from a point packet (x, y, width, alpha).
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


# Draw a closed ring from a point packet. The ring is the same as _strand but
# repeats the first point at the end.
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


func _draw_fissures() -> void:
	for l in range(FISSURE_LINES):
		var offset := l * FISSURE_POINTS * 4
		# A dark rift under a warm, hot core.
		_strand(_fissures_layer, _fissures, offset, FISSURE_POINTS, RIFT, 2.2, 0.8)
		_strand(_fissures_layer, _fissures, offset, FISSURE_POINTS, WARM, 0.8, 1.0)


func _draw_shock() -> void:
	for r in range(SHOCK_RINGS):
		_ring(_shock_layer, _shock, r * SHOCK_POINTS * 4, SHOCK_POINTS, SHOCK_TINT, 1.0)


func _draw_teeth() -> void:
	for i in range(TOOTH_COUNT):
		var k := i * 5
		var alpha := _teeth[k + 4]
		var length := _teeth[k + 3] * _unit
		if alpha <= 0.01 or length <= 0.1:
			continue
		var base := Vector2(_teeth[k], _teeth[k + 1]) * _unit
		var dir := Vector2.from_angle(_teeth[k + 2])
		var side := dir.orthogonal() * 3.2 * _unit
		var tip := base + dir * length
		_teeth_layer.draw_colored_polygon(PackedVector2Array([base - side, tip, base + side]), Color(ROCK.r, ROCK.g, ROCK.b, alpha))
		# A warm edge along the upper part of the tooth.
		_teeth_layer.draw_line(base + dir * length * 0.6, tip, Color(WARM.r, WARM.g, WARM.b, alpha * 0.7), maxf(1.2 * _unit, 1.0))


func _draw_ridge() -> void:
	_strand(_ridge_layer, _ridge, 0, RIDGE_POINTS, WARM.lightened(0.2), 2.0, 1.0)
	_strand(_ridge_layer, _ridge, 0, RIDGE_POINTS, Color(1.0, 0.95, 0.85), 0.8, 1.0)


func _draw_chunks() -> void:
	for i in range(CHUNK_COUNT):
		var k := i * 5
		var alpha := _chunks[k + 4]
		var size := _chunks[k + 3] * _unit
		if alpha <= 0.01 or size <= 0.1:
			continue
		var center := Vector2(_chunks[k], _chunks[k + 1]) * _unit
		var angle := _chunks[k + 2]
		var corners := PackedVector2Array([
			center + Vector2(-1.0, -0.6).rotated(angle) * size,
			center + Vector2(1.0, -0.4).rotated(angle) * size,
			center + Vector2(0.8, 0.7).rotated(angle) * size,
			center + Vector2(-0.9, 0.5).rotated(angle) * size,
		])
		_chunks_layer.draw_colored_polygon(corners, Color(ROCK.r, ROCK.g, ROCK.b, alpha))


func _draw_dust() -> void:
	var step := 2 if _mobile else 1
	for i in range(0, DUST_COUNT, step):
		var k := i * 5
		var alpha := _dust[k + 2]
		if alpha <= 0.01:
			continue
		var radius := maxf(_dust[k + 3] * _unit, 0.6)
		var colour := Color.from_hsv(fposmod(_dust[k + 4], 1.0), DUST_SATURATION, 0.85, clampf(alpha, 0.0, 1.0))
		_dust_layer.draw_circle(Vector2(_dust[k], _dust[k + 1]) * _unit, radius, colour)
