extends Control
## Presentation-only transition with a GPU curtain and optional native sparks.
## The caller switches the underlying
## menu at progress 0.5, when the fire curtain covers the entire viewport.
const FIRE = preload("res://Scripts/Shaders/BattleFireReveal.gdshader")
const FLAME_TEXTURE = preload("res://Assets/VFX/Campaign/fire_plume_source.png")
var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		_sync_uniforms()
var force_fallback := false
var _origin := Vector2(0.92, 0.9)
var _material: ShaderMaterial
var _sparks: Control
var _library_wipe: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var curtain := ColorRect.new()
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = FIRE
	_material.set_shader_parameter("flame_texture", FLAME_TEXTURE)
	curtain.material = _material
	add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The shared effect uses the optional C/C++ kernel when installed and the
	# equivalent GDScript sampler otherwise. The flame curtain stays on the GPU.
	_sparks = load("res://Scripts/UI/CampaignArenaFX.gd").new()
	_sparks.set("effect", 0)
	_sparks.set("intensity", 0.9)
	_sparks.set("force_fallback", force_fallback)
	add_child(_sparks)
	_sparks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_library_wipe = preload("res://Scripts/UI/VFXAmbientStudy.gd").new()
	_library_wipe.set("style", 5)
	_library_wipe.set("force_fallback", force_fallback)
	_library_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_library_wipe.modulate.a = 0.22
	add_child(_library_wipe)
	_library_wipe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_library_wipe.set_process(false) # synchronized to the actual transition
	resized.connect(_sync_uniforms)
	_sync_uniforms()

func set_origin_uv(value: Vector2) -> void:
	_origin = Vector2(clampf(value.x, 0.0, 1.0), clampf(value.y, 0.0, 1.0))
	_sync_uniforms()

func _sync_uniforms() -> void:
	if not _material:
		return
	var aspect := maxf(0.01, size.x / maxf(size.y, 1.0))
	var far_x := maxf(_origin.x, 1.0 - _origin.x) * aspect
	var far_y := maxf(_origin.y, 1.0 - _origin.y)
	_material.set_shader_parameter("origin", _origin)
	_material.set_shader_parameter("aspect_ratio", aspect)
	_material.set_shader_parameter("reach", sqrt(far_x * far_x + far_y * far_y) + 0.5)
	_material.set_shader_parameter("progress", progress)
	if is_instance_valid(_sparks):
		_sparks.modulate.a = sin(progress * PI)
	if is_instance_valid(_library_wipe):
		_library_wipe.set("elapsed", progress * 2.0)
		_library_wipe.queue_redraw()
