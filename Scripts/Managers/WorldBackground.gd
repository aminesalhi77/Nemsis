extends CanvasLayer
class_name WorldBackground

## Screen-space sky: no gameplay input or camera transform.
const NEBULA_PATH: String = "res://Assets/Environment/Space_Nebula.png"
const STAR_PATH: String = "res://Assets/Environment/Particles/Star_Particle.png"
const DRIFT_SHADER: Shader = preload("res://Assets/Environment/Shaders/NebulaDrift.gdshader")

@export_group("World Sky Backdrop")
@export var use_sky_backdrop: bool = true
@export_range(0.0, 1.0) var sky_backdrop_dim: float = 0.20
var target_camera: Camera2D = null
var _sky_rect: ColorRect
var _stars: GPUParticles2D
var _star_material: ParticleProcessMaterial

func _ready() -> void:
	layer = -100
	if not use_sky_backdrop:
		return
	_sky_rect = ColorRect.new()
	_sky_rect.name = "DriftingNebula"
	_sky_rect.color = Color.WHITE
	_sky_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = DRIFT_SHADER
	shader_material.set_shader_parameter("nebula", load(NEBULA_PATH) as Texture2D)
	_sky_rect.material = shader_material
	add_child(_sky_rect)
	var dim := ColorRect.new()
	dim.name = "SkyDim"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.01, 0.04, sky_backdrop_dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_star_material = ParticleProcessMaterial.new()
	_star_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_star_material.particle_flag_disable_z = true
	_star_material.gravity = Vector3(0, 10, 0)
	_star_material.direction = Vector3(0, 1, 0)
	_star_material.spread = 8.0
	_star_material.initial_velocity_min = 0.0
	_star_material.initial_velocity_max = 3.0
	_star_material.scale_min = 0.35
	_star_material.scale_max = 0.85
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	gradient.colors = PackedColorArray([Color(0.7, 0.85, 1.0, 0.0), Color(0.7, 0.85, 1.0, 0.7), Color(0.7, 0.85, 1.0, 0.7), Color(0.7, 0.85, 1.0, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	_star_material.color_ramp = ramp
	_stars = GPUParticles2D.new()
	_stars.name = "TwinklingStars"
	_stars.texture = load(STAR_PATH) as Texture2D
	_stars.process_material = _star_material
	_stars.amount = 100
	_stars.lifetime = 8.0
	_stars.preprocess = 8.0
	_stars.emitting = true
	add_child(_stars)
	get_viewport().size_changed.connect(_resize_stars)
	_resize_stars()

func _resize_stars() -> void:
	if not is_instance_valid(_stars):
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	_stars.position = viewport_size * 0.5
	_stars.visibility_rect = Rect2(-viewport_size, viewport_size * 2.0)
	_star_material.emission_box_extents = Vector3(viewport_size.x * 0.5, viewport_size.y * 0.5, 0.0)

func set_camera(cam: Camera2D) -> void:
	target_camera = cam

func has_sky_backdrop() -> bool:
	return use_sky_backdrop and is_instance_valid(_sky_rect)

func get_camera_offset() -> Vector2:
	if target_camera and is_instance_valid(target_camera):
		return target_camera.global_position
	var vp: Viewport = get_viewport()
	if vp and vp.get_camera_2d():
		return vp.get_camera_2d().global_position
	return Vector2.ZERO
