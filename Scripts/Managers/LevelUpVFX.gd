extends Node
class_name LevelUpVFX

const LEVELUP_TEX_PATH: String = "res://Assets/VFX/levelup_vfx.png"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"

static func spawn_world_burst(parent_node: Node, world_pos: Vector2) -> void:
	if not parent_node or not is_instance_valid(parent_node):
		return

	var particles := GPUParticles2D.new()
	particles.name = "LevelUpPillarBurst"
	particles.z_index = 40
	particles.z_as_relative = false
	particles.position = world_pos + Vector2(0.0, -36.0)
	particles.one_shot = true
	particles.explosiveness = 0.88
	particles.amount = 14
	particles.lifetime = 0.95

	if ResourceLoader.exists(LEVELUP_TEX_PATH):
		particles.texture = load(LEVELUP_TEX_PATH) as Texture2D

	if ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
		var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
		if shd:
			var sm := ShaderMaterial.new()
			sm.shader = shd
			particles.material = sm
	else:
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		particles.material = cm

	var p_mat := ParticleProcessMaterial.new()
	p_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p_mat.emission_box_extents = Vector3(18.0, 6.0, 1.0)
	p_mat.direction = Vector3(0.0, -1.0, 0.0)
	p_mat.spread = 14.0
	p_mat.initial_velocity_min = 38.0
	p_mat.initial_velocity_max = 88.0
	p_mat.gravity = Vector3(0.0, -25.0, 0.0)
	p_mat.scale_min = 0.14
	p_mat.scale_max = 0.28

	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 0.96, 0.65, 0.0),
		Color(1.0, 0.88, 0.35, 1.0),
		Color(1.0, 0.72, 0.22, 0.75),
		Color(1.0, 0.88, 0.35, 0.0)
	])
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.68, 1.0])
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad
	p_mat.color_ramp = ramp

	particles.process_material = p_mat
	parent_node.add_child(particles)
	particles.emitting = true

	parent_node.get_tree().create_timer(1.35).timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free()
	)

static func spawn_ui_burst(canvas_parent: Node, screen_pos: Vector2) -> void:
	spawn_world_burst(canvas_parent, screen_pos)
