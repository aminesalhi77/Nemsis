extends Control

## Drifting embers over the main menu key art.
##
## Drawn with a CPUParticles2D (works on every Android GPU, unlike GPUParticles2D)
## and a dot texture generated at runtime, so it adds no art files. The emitter
## re-fits itself to the viewport whenever the menu re-lays out.

const SPARK_COUNT: int = 42

@export var spark_amount: int = SPARK_COUNT
@export var rise_speed_min: float = 12.0
@export var rise_speed_max: float = 40.0
@export var ember_warm: Color = Color("ffb04a")
@export var ember_cool: Color = Color("b96bff")

var _particles: CPUParticles2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _particles == null:
		_build_particles()
	resized.connect(_sync_emitter)
	_sync_emitter()

func _build_particles() -> void:
	_particles = CPUParticles2D.new()
	_particles.name = "Sparks"
	_particles.emitting = true
	_particles.amount = maxi(1, spark_amount)
	_particles.lifetime = 7.5
	_particles.preprocess = 5.0
	_particles.local_coords = false
	_particles.texture = _make_dot_texture()

	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles.direction = Vector2(0.0, -1.0)
	_particles.spread = 26.0
	_particles.gravity = Vector2(0.0, -6.0)
	_particles.initial_velocity_min = rise_speed_min
	_particles.initial_velocity_max = rise_speed_max
	_particles.damping_min = 2.0
	_particles.damping_max = 6.0
	_particles.angle_min = 0.0
	_particles.angle_max = 360.0
	_particles.scale_amount_min = 0.22
	_particles.scale_amount_max = 0.7

	# Warm at birth, cooling to violet before fading out.
	var ramp := Gradient.new()
	ramp.set_color(0, Color(ember_warm, 0.0))
	ramp.set_color(1, Color(ember_cool, 0.0))
	ramp.add_point(0.12, Color(ember_warm, 0.85))
	ramp.add_point(0.55, Color(1.0, 0.55, 0.22, 0.55))
	ramp.add_point(0.85, Color(ember_cool, 0.28))
	_particles.color_ramp = ramp

	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.35))
	fade.add_point(Vector2(0.35, 1.0))
	fade.add_point(Vector2(1.0, 0.15))
	_particles.scale_amount_curve = fade

	add_child(_particles)

## Soft round dot, generated once so the effect needs no PNG in the repo.
func _make_dot_texture() -> Texture2D:
	const SIZE: int = 24
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var centre := float(SIZE - 1) * 0.5
	for y in range(SIZE):
		for x in range(SIZE):
			var d: float = Vector2(float(x) - centre, float(y) - centre).length() / centre
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)

func _sync_emitter() -> void:
	if _particles == null:
		return
	# Emit from a band just under the bottom edge so sparks drift up through frame.
	_particles.position = Vector2(size.x * 0.5, size.y + 12.0)
	_particles.emission_rect_extents = Vector2(maxf(40.0, size.x * 0.5), 10.0)
