extends Control
## Presentation-only effects for Arena I. Place over the relevant UI element;
## this layer never receives input, mutates progression, or grants rewards.
## Still images under this layer remain still: the animated light is separate.
@export_enum("Ambient", "Level", "Boss", "Fight") var effect: int = 0
@export var reduced_motion := false
@export var force_fallback := false
@export var enable_heat_shader := false
@export_range(0.0, 1.0, 0.05) var intensity := 0.8
@export var ember_color := Color("ff8a32")
@export var highlight_color := Color("ffe1a0")
var _elapsed := 0.0
var _redraw_elapsed := 0.0
var _native_fx: RefCounted
const HEAT_SHADER = preload("res://Scripts/Shaders/CampaignEmberHaze.gdshader")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	# The optional GDExtension is installed separately. Missing binaries must not
	# prevent the game from loading or affect combat, progression or input.
	if not force_fallback and effect in [0, 1, 2] and ClassDB.class_exists("NemsisCampaignFX"):
		_native_fx = ClassDB.instantiate("NemsisCampaignFX") as RefCounted
	if effect == 0 and enable_heat_shader:
		var haze := ColorRect.new()
		haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = HEAT_SHADER
		material.set_shader_parameter("strength", 0.12 * clampf(intensity, 0.0, 1.0))
		material.set_shader_parameter("motion_speed", 0.0 if reduced_motion else 0.35)
		haze.material = material
		add_child(haze)
		haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or reduced_motion:
		return
	_elapsed = fposmod(_elapsed + clampf(delta, 0.0, 0.1), 600.0)
	_redraw_elapsed += maxf(delta, 0.0)
	if _redraw_elapsed >= 1.0 / 30.0:
		_redraw_elapsed = fmod(_redraw_elapsed, 1.0 / 30.0)
		queue_redraw()

func _draw() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	var power := clampf(intensity, 0.0, 1.0)
	if power <= 0.0:
		return
	match effect:
		0: _draw_ambient(power)
		1: _draw_node(power, false)
		2: _draw_node(power, true)
		3: _draw_fight(power)

func _warm(alpha: float) -> Color:
	return Color(ember_color.r, ember_color.g, ember_color.b, clampf(alpha, 0.0, 1.0))

func _shine(alpha: float) -> Color:
	return Color(highlight_color.r, highlight_color.g, highlight_color.b, clampf(alpha, 0.0, 1.0))

## Small translucent circles produce a low-cost soft glow; no blend mode or
## project-wide lighting is changed. Motes stay away from the center labels.
func _glow(center: Vector2, radius: float, opacity: float) -> void:
	for layer in range(3, 0, -1):
		var scale := 1.0 + float(layer) * 0.65
		draw_circle(center, radius * scale, _warm(opacity * 0.06 / float(layer)))

func _spark(center: Vector2, radius: float, opacity: float) -> void:
	_glow(center, radius, opacity)
	draw_circle(center, radius, _warm(opacity * 0.55))
	draw_circle(center, maxf(0.5, radius * 0.35), _shine(opacity * 0.75))

func _draw_ambient(power: float) -> void:
	var phase := 0.0 if reduced_motion else _elapsed
	var pulse := 0.5 + 0.5 * sin(phase * 1.1)
	var base := minf(size.x, size.y)
	# Gentle glow at map edges, never a solid flash across level markers.
	_glow(Vector2(size.x * 0.09, size.y * 0.9), base * 0.10, power * (0.30 + pulse * 0.12))
	_glow(Vector2(size.x * 0.92, size.y * 0.86), base * 0.09, power * (0.28 + pulse * 0.1))
	var count := 7 if reduced_motion else 28
	if _native_fx:
		var points: PackedFloat32Array = _native_fx.call("sample_embers", size.x, size.y, phase, power, count)
		if points.size() == count * 4:
			for i in range(count):
				_spark(Vector2(points[i * 4], points[i * 4 + 1]), points[i * 4 + 3], points[i * 4 + 2])
			return
	for i in range(count):
		var x_seed := fposmod(float(i * 157 + 31), 991.0) / 991.0
		var progress := fposmod(float(i) * 0.193 + phase * (0.025 + float(i % 5) * 0.006), 1.0)
		var x := size.x * (0.04 + x_seed * 0.92) + sin(phase * 0.75 + float(i)) * base * 0.009
		var y := size.y * (0.97 - progress * 0.9)
		var fade := sin(progress * PI) * power * 0.60
		_spark(Vector2(x, y), 0.9 + float(i % 3) * 0.45, fade)

func _draw_node(power: float, boss: bool) -> void:
	var phase := 0.0 if reduced_motion else _elapsed
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.36
	var pulse := 0.5 + 0.5 * sin(phase * (1.55 if boss else 1.2))
	var ring_alpha := power * (0.18 + pulse * (0.22 if boss else 0.13))
	# Ring stays outside the number; the boss effect uses more sparks, not a
	# large center flash, so level text and status stay readable.
	draw_arc(center, radius, 0.0, TAU, 48, _warm(ring_alpha), 2.0, true)
	draw_arc(center, radius + 3.0, 0.0, TAU, 48, _warm(ring_alpha * 0.22), 2.0, true)
	var count := 4 if reduced_motion else (12 if boss else 7)
	if _native_fx and _native_fx.has_method("sample_ring"):
		var points: PackedFloat32Array = _native_fx.call("sample_ring", size.x, size.y, phase, power, count, boss)
		if points.size() == count * 4:
			for i in range(count):
				_spark(Vector2(points[i * 4], points[i * 4 + 1]), points[i * 4 + 3], points[i * 4 + 2])
			return
	for i in range(count):
		var angle := float(i) * TAU / float(count) + phase * (0.27 if boss else 0.18)
		var offset := radius + 3.0 + sin(phase * 1.3 + float(i)) * 2.0
		var point := center + Vector2(cos(angle), sin(angle)) * offset
		_spark(point, 1.2 if boss else 0.9, power * (0.30 + 0.25 * sin(phase * 1.8 + float(i))))

func _draw_fight(power: float) -> void:
	var phase := 0.0 if reduced_motion else _elapsed
	var pulse := 0.5 + 0.5 * sin(phase * 1.4)
	var inset := 3.0
	# Draw near the border so the live button text is not obscured.
	draw_rect(Rect2(Vector2(inset, inset), size - Vector2.ONE * inset * 2.0), _warm(power * (0.10 + pulse * 0.12)), false, 2.0)
	var progress := 0.5 if reduced_motion else fposmod(phase * 0.20, 1.0)
	var center := Vector2(lerpf(size.x * 0.12, size.x * 0.88, progress), size.y * 0.12)
	var fade := sin(progress * PI) * power
	_spark(center, 2.0, fade * 0.65)
	draw_line(center + Vector2(-6, 0), center + Vector2(6, 0), _shine(fade * 0.65), 1.0, true)
	draw_line(center + Vector2(0, -4), center + Vector2(0, 4), _shine(fade * 0.5), 1.0, true)
