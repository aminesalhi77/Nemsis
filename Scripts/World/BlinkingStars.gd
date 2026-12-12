extends Node2D
## Reusable visual-only star field. Nothing is added to the map until explicitly
## instantiated by the new background; it never handles input or touches saves.

@export_range(1, 400, 1) var star_count: int = 100
@export var field_size: Vector2 = Vector2(1920.0, 1080.0)
@export var random_seed: int = 74291
@export_range(0.0, 4.0, 0.1) var drift_multiplier: float = 1.0
@export_range(1.0, 60.0, 1.0) var refresh_fps: float = 24.0

var _stars: Array[Dictionary] = []
var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0

func _ready() -> void:
	_build_stars()
	queue_redraw()

func _build_stars() -> void:
	_stars.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	for i in range(star_count):
		_stars.append({
			"position": Vector2(rng.randf(), rng.randf()) * field_size,
			"radius": rng.randf_range(0.9, 2.4),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.55, 1.7),
			"brightness": rng.randf_range(0.55, 1.0),
			"tint": Color(0.76, 0.73, 1.0) if rng.randf() < 0.3 else Color(0.89, 0.93, 1.0),
		})

func _process(delta: float) -> void:
	_elapsed += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 1.0 / maxf(1.0, refresh_fps):
		_redraw_elapsed = fmod(_redraw_elapsed, 1.0 / maxf(1.0, refresh_fps))
		queue_redraw()

func _draw() -> void:
	for star: Dictionary in _stars:
		var pulse: float = 0.10 + 0.90 * (0.5 + 0.5 * sin(_elapsed * float(star["speed"]) + float(star["phase"])))
		var alpha: float = float(star["brightness"]) * pulse
		var tint: Color = star["tint"]
		var original: Vector2 = star["position"]
		var drift: float = (3.0 + float(star["radius"]) * 3.0) * drift_multiplier
		var pos := Vector2(fposmod(original.x - _elapsed * drift, field_size.x), original.y)
		var radius: float = float(star["radius"])
		# Three concentric low-alpha circles give each star a soft halo without
		# allocating a texture, shader material, or node for every particle.
		draw_circle(pos, radius * 3.2, Color(tint.r, tint.g, tint.b, alpha * 0.055))
		draw_circle(pos, radius * 1.8, Color(tint.r, tint.g, tint.b, alpha * 0.16))
		draw_circle(pos, radius, Color(tint.r, tint.g, tint.b, alpha))
