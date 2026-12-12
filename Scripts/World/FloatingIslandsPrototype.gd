extends Node2D
## Isolated visual calibration scene; never instantiated by the playable map.
## Grid sizes and positions are provisional and do not represent real capacity.
const Backdrop = preload("res://Scripts/World/FloatingSpaceBackdrop.gd")
const Guide = preload("res://Scripts/World/IslandGridGuide.gd")
const Grids = preload("res://Scripts/World/SeparateIslandGrids.gd")
const GridRuntime = preload("res://Scripts/World/IslandGridRuntime.gd")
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
var _guide: Variant = null
var _grid_runtime = GridRuntime.new()
var _next_marker_id: int = 0
var _preview: Dictionary = {}
var _footprint: int = 0 # No grid until a test footprint is selected.
var _status: Label

func _ready() -> void:
	if not _grid_runtime.configure(trial_islands):
		push_error("Invalid prototype island layout")
		return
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
	_guide = Guide.new()
	_guide.name = "TrialGridGuide"
	_guide.islands = trial_islands
	_guide.z_index = 3
	add_child(_guide)
	_setup_trial_controls()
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

func _setup_trial_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PrototypeControls"
	add_child(layer)
	var column := VBoxContainer.new()
	column.position = Vector2(12, 12)
	layer.add_child(column)
	var row := HBoxContainer.new()
	column.add_child(row)
	for side in range(1, 5):
		var button := Button.new()
		button.text = "%d×%d" % [side, side]
		button.custom_minimum_size = Vector2(58, 44)
		var selected_size: int = side
		button.pressed.connect(func() -> void: _set_footprint(selected_size))
		row.add_child(button)
	var clear := Button.new()
	clear.text = "Clear markers"
	clear.custom_minimum_size.y = 44
	clear.pressed.connect(_clear_markers)
	row.add_child(clear)
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size.y = 44
	done.pressed.connect(_end_placement)
	row.add_child(done)
	_status = Label.new()
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color.BLACK)
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	column.add_child(_status)
	_update_status()

func _set_footprint(side: int) -> void:
	_footprint = clampi(side, 1, 4)
	_update_guide()

func _end_placement() -> void:
	_footprint = 0
	_preview.clear()
	_update_guide()

func _clear_markers() -> void:
	_grid_runtime.clear()
	_update_guide()

func _update_status() -> void:
	if _status:
		_status.text = "TEST ONLY • choose a footprint" if _footprint == 0 else "TEST ONLY • %d×%d • tap a green area to place a temporary marker" % [_footprint, _footprint]

func _update_guide() -> void:
	if not _guide:
		return
	_guide.occupied_by_island = _grid_runtime.occupancy_snapshot()
	_guide.preview = _preview
	_guide.placement_active = _footprint > 0
	_guide.preview_size = Vector2i(_footprint, _footprint)
	_guide.preview_valid = _footprint > 0 and not _preview.is_empty() and _grid_runtime.can_set(
		"new_marker", _preview.get("island_id", ""), _preview.get("cell", Vector2i.ZERO),
		Vector2i(_footprint, _footprint))
	_guide.queue_redraw()
	_update_status()

func _point_from_screen(screen_point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_point

func _update_preview(screen_point: Vector2) -> void:
	if _footprint == 0:
		return
	_preview = Grids.locate_point(_point_from_screen(screen_point), trial_islands)
	_update_guide()

func _place_marker() -> void:
	if _footprint == 0 or _preview.is_empty():
		return
	var island_id: String = _preview["island_id"]
	var cell: Vector2i = _preview["cell"]
	var size := Vector2i(_footprint, _footprint)
	var marker_id := "marker_%d" % _next_marker_id
	if not _grid_runtime.set_footprint(marker_id, island_id, cell, size):
		return
	_next_marker_id += 1
	_update_guide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_preview(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_update_preview(event.position)
		_place_marker()
	elif event is InputEventScreenTouch and event.pressed:
		_update_preview(event.position)
		_place_marker()
	elif event is InputEventScreenDrag:
		_update_preview(event.position)
