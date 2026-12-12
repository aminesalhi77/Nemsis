extends Node2D
## Isolated visual calibration scene; never instantiated by the playable map.
## Grid sizes and positions are provisional and do not represent real capacity.
const Backdrop = preload("res://Scripts/World/FloatingSpaceBackdrop.gd")
const Guide = preload("res://Scripts/World/IslandGridGuide.gd")
const ISLAND_ART: Texture2D = preload("res://Assets/Environment/FloatingIslands/Islands_Uncropped_Candidate.png")
const PORTAL_TEXTURE: Texture2D = preload("res://Assets/Environment/Portal_Vortex.png")
const PORTAL_SHADER: Shader = preload("res://Scripts/Shaders/GroundedPortal.gdshader")
const ART_SIZE := Vector2(1244.0, 864.0)

# Image-coordinate examples to inspect on PC; not approved placement bounds.
var trial_islands: Array = [
	{"id": "upper_left", "origin": Vector2(369, 125), "axis_x": Vector2(23, 11.5), "axis_y": Vector2(-23, 11.5), "size": Vector2i(6, 6)},
	{"id": "front", "origin": Vector2(595, 378), "axis_x": Vector2(23, 11.5), "axis_y": Vector2(-23, 11.5), "size": Vector2i(6, 6)},
	{"id": "right", "origin": Vector2(898, 285), "axis_x": Vector2(23, 11.5), "axis_y": Vector2(-23, 11.5), "size": Vector2i(5, 5)}
]
var _camera: Camera2D

func _ready() -> void:
	var space := Backdrop.new()
	space.name = "SpaceBackdrop"
	space.field_size = ART_SIZE
	add_child(space)
	var island := Sprite2D.new()
	island.name = "IslandsDraft"
	island.texture = ISLAND_ART
	island.centered = false
	island.z_index = 1
	add_child(island)
	var portal := Sprite2D.new()
	portal.name = "OriginalAnimatedPortal"
	portal.texture = PORTAL_TEXTURE
	# Approximate only. The generated arch and original vortex differ in shape.
	portal.position = Vector2(949, 111)
	portal.scale = Vector2(0.25, 0.29)
	portal.z_index = 2
	var mat := ShaderMaterial.new()
	mat.shader = PORTAL_SHADER
	portal.material = mat
	add_child(portal)
	var guide := Guide.new()
	guide.name = "TrialGridGuide"
	guide.islands = trial_islands
	guide.z_index = 3
	add_child(guide)
	_camera = Camera2D.new()
	_camera.name = "PrototypeCamera"
	_camera.position = ART_SIZE * 0.5
	add_child(_camera)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()

func _fit_camera() -> void:
	if not _camera:
		return
	var viewport_size: Vector2 = get_viewport_rect().size
	var fit: float = minf(viewport_size.x / ART_SIZE.x, viewport_size.y / ART_SIZE.y)
	_camera.zoom = Vector2.ONE * maxf(0.01, fit)
