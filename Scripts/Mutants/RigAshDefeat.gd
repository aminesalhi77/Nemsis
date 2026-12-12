extends Node2D
class_name RigAshDefeat
## One deterministic, presentation-only grey-ash effect shared by all rigs.
## A bounded cloud of specks is sampled in rig space; it does not read or alter
## gameplay, allocate particle nodes, or depend on the mutant's bone names.
const COUNT: int = 96
const TOTAL: float = 2.0
var _time: float = 0.0
var _height: float = 1.0
var _width: float = 1.0
var _specks: Array[Dictionary] = []

func setup(master_size: Vector2) -> void:
	_height = maxf(1.0, master_size.y)
	_width = maxf(1.0, master_size.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = 73921
	_specks.clear()
	for i in range(COUNT):
		var angle: float = rng.randf_range(0.0, TAU)
		var radial: float = sqrt(rng.randf())
		# The cloud is centered inside the actor bounds, rather than copying art.
		var origin := Vector2(cos(angle) * radial * _width * 0.33, -_height * (0.52 + sin(angle) * radial * 0.36))
		var velocity := Vector2(rng.randf_range(-0.20, 0.20) * _width, rng.randf_range(-0.22, 0.02) * _height)
		_specks.append({"origin": origin, "velocity": velocity, "delay": rng.randf_range(0.0, 0.24), "size": rng.randf_range(0.004, 0.012) * _height, "shade": rng.randf_range(0.47, 0.78), "spin": rng.randf_range(-PI, PI)})
	sample(0.0)

func sample(seconds: float) -> void:
	_time = clampf(seconds, 0.0, TOTAL)
	queue_redraw()

func _draw() -> void:
	var burst_age: float = _time - 0.22
	if burst_age < 0.0:
		return
	# One soft flash and expanding ash halo, not a colored body-part explosion.
	var flash: float = 1.0 - smoothstep(0.0, 0.18, burst_age)
	var center := Vector2(0.0, -_height * 0.48)
	draw_circle(center, _height * (0.06 + minf(burst_age, 0.18) * 0.7), Color(0.8, 0.8, 0.8, flash * 0.24))
	for particle in _specks:
		var age: float = burst_age - float(particle["delay"])
		if age < 0.0:
			continue
		var origin: Vector2 = particle["origin"]
		var velocity: Vector2 = particle["velocity"]
		var point: Vector2 = origin + velocity * age + Vector2(0.0, _height * 0.30 * age * age)
		point.y = minf(point.y, -_height * 0.008)
		var opacity: float = (1.0 - smoothstep(1.0, 1.65, age)) * 0.85
		var shade: float = float(particle["shade"])
		var size: float = float(particle["size"]) * (1.0 - 0.5 * smoothstep(0.0, 1.6, age))
		var rotation: float = float(particle["spin"]) + age * 1.7
		var axis := Vector2.from_angle(rotation) * size
		var side := Vector2(-axis.y, axis.x) * 0.55
		draw_colored_polygon(PackedVector2Array([point + axis, point + side, point - axis, point - side]), Color(shade, shade, shade, opacity))
