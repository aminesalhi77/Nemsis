extends Node2D
## One-shot presentation for campaign boss passive activations. It never touches
## combat state. Newer optional native builds sample sparks in C; old or absent
## extensions use the matching GDScript formula.
var ability := ""
var playback_speed := 1.0
var force_fallback := false
var duration := 0.9
var _elapsed := 0.0
var _native: RefCounted
const COUNT := 30
const RADIUS := 115.0
const POWER := 0.85

func _ready() -> void:
	if not force_fallback and ClassDB.class_exists("NemsisCampaignFX"):
		var candidate := ClassDB.instantiate("NemsisCampaignFX") as RefCounted
		if candidate and candidate.has_method("sample_boss_burst"):
			_native = candidate
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += maxf(delta, 0.0) * clampf(playback_speed, 0.25, 4.0)
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var t := clampf(_elapsed / duration, 0.0, 1.0)
	var fade := sin(t * PI)
	var color := Color("ff5735") if ability == "fury" else (Color("ffd078") if ability == "second_wind" else Color("ff8840"))
	# Flattened arcs stay around the feet instead of obscuring the boss portrait.
	draw_set_transform(Vector2(0, 52), 0.0, Vector2(1.0, 0.32))
	var ring_radius := lerpf(30.0, RADIUS, 1.0 - pow(1.0 - t, 2.0))
	draw_arc(Vector2.ZERO, ring_radius + 5.0, 0.0, TAU, 48, Color(color.r, color.g, color.b, fade * 0.12), 7.0, true)
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 48, Color(color.r, color.g, color.b, fade * 0.7), 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var points := PackedFloat32Array()
	if _native:
		points = _native.call("sample_boss_burst", RADIUS, t, POWER, COUNT)
	if points.size() != COUNT * 4:
		points = _fallback_points(t)
	for i in range(COUNT):
		var pos := Vector2(points[i * 4], points[i * 4 + 1])
		var alpha := points[i * 4 + 2]
		var r := points[i * 4 + 3]
		draw_circle(pos, r * 3.4, Color(color.r, color.g, color.b, alpha * 0.10))
		draw_line(pos + Vector2(0, r * 3.0), pos, Color(color.r, color.g, color.b, alpha * 0.5), 1.2, true)
		draw_circle(pos, r, Color(color.r, color.g, color.b, alpha))
		draw_circle(pos, r * 0.42, Color(1.0, 0.91, 0.72, alpha))

func _fallback_points(t: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(COUNT * 4)
	var fade := sin(t * PI) * POWER
	for i in range(COUNT):
		var angle := float(i) * TAU / float(COUNT) + float(i % 3) * 0.11
		var travel := RADIUS * (0.20 + 0.80 * t) * (0.68 + float(i % 5) * 0.08)
		result[i * 4] = cos(angle) * travel
		result[i * 4 + 1] = sin(angle) * travel * 0.55 - RADIUS * t * 0.38
		result[i * 4 + 2] = fade * (0.45 + float(i % 4) * 0.12)
		result[i * 4 + 3] = 1.2 + float(i % 3) * 0.5
	return result
