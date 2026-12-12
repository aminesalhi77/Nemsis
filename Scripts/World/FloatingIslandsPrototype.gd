extends Node2D
## Isolated visual calibration scene; never instantiated by the playable map.
## Grid sizes and positions are provisional and do not represent real capacity.
const Backdrop = preload("res://Scripts/World/FloatingSpaceBackdrop.gd")
const Guide = preload("res://Scripts/World/IslandGridGuide.gd")
const Grids = preload("res://Scripts/World/SeparateIslandGrids.gd")
const GridRuntime = preload("res://Scripts/World/IslandGridRuntime.gd")
const WorldAdapter = preload("res://Scripts/World/IslandWorldAdapter.gd")
const BuildingArt = preload("res://Scripts/World/IslandBuildingArtPreview.gd")
const ISLAND_ART: Texture2D = preload("res://Assets/Environment/FloatingIslands/Islands_Upscaled_Candidate.png")
const PORTAL_TEXTURE: Texture2D = preload("res://Assets/Environment/Portal_Vortex.png")
const PORTAL_SHADER: Shader = preload("res://Scripts/Shaders/GroundedPortal.gdshader")
const ART_SIZE := Vector2(1244.0, 864.0)
const TRIAL_BUILDINGS: Array[String] = [
	"Aviary", "Blacksmith", "BuilderHut", "CoralReefTemple", "CrystalFont",
	"DNASplicer", "DefenseTower", "GoldMine", "GoldVault", "ImperialStatue",
	"LavaDragonLair", "LushForest", "ManaWell", "Marketplace", "MilitaryBarracks", "TownHall"
]

# Image-coordinate examples to inspect on PC; not approved placement bounds.
var trial_islands: Array = [
	{"id": "upper_left", "global_origin": Vector2i(0, 0), "origin": Vector2(369, 125), "axis_x": Vector2(23, 11.5), "axis_y": Vector2(-23, 11.5), "size": Vector2i(6, 6)},
	{"id": "front", "global_origin": Vector2i(20, 0), "origin": Vector2(595, 378), "axis_x": Vector2(23, 11.5), "axis_y": Vector2(-23, 11.5), "size": Vector2i(6, 6)},
	{"id": "right", "global_origin": Vector2i(40, 0), "origin": Vector2(898, 285), "axis_x": Vector2(23, 11.5), "axis_y": Vector2(-23, 11.5), "size": Vector2i(5, 5)}
]
var _camera: Camera2D
var _guide: Variant = null
var _grid_runtime = GridRuntime.new()
var _world_adapter = WorldAdapter.new()
var _next_marker_id: int = 0
var _preview: Dictionary = {}
var _footprint: int = 0 # Zero means placement is inactive.
var _preview_size: Vector2i = Vector2i.ONE
var _building_path: String = ""
var _building_spec: Dictionary = {}
var _art_selector: OptionButton
var _level_spinner: SpinBox
var _art_container: Node2D
var _status: Label

func _ready() -> void:
	if not _world_adapter.configure(trial_islands) or not _grid_runtime.configure(trial_islands):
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
	# 2x art displayed at original coordinate scale; grid and portal stay aligned.
	island.scale = Vector2(0.5, 0.5)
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
	_art_container = Node2D.new()
	_art_container.name = "TemporaryBuildingArt"
	add_child(_art_container)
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
	var art_row := HBoxContainer.new()
	column.add_child(art_row)
	_art_selector = OptionButton.new()
	_art_selector.add_item("Marker only")
	_art_selector.set_item_metadata(0, "")
	for building_name: String in TRIAL_BUILDINGS:
		_art_selector.add_item(building_name)
		_art_selector.set_item_metadata(_art_selector.item_count - 1, "res://Scenes/Buildings/%s.tscn" % building_name)
	_art_selector.item_selected.connect(_on_art_selected)
	art_row.add_child(_art_selector)
	_level_spinner = SpinBox.new()
	_level_spinner.min_value = 1
	_level_spinner.max_value = 10
	_level_spinner.value = 1
	_level_spinner.prefix = "Level "
	_level_spinner.value_changed.connect(_on_art_level_changed)
	art_row.add_child(_level_spinner)
	_status = Label.new()
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color.BLACK)
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	column.add_child(_status)
	_update_status()

func _set_footprint(side: int) -> void:
	_building_path = ""
	_building_spec.clear()
	if _art_selector:
		_art_selector.select(0)
	_footprint = clampi(side, 1, 4)
	_preview_size = Vector2i(_footprint, _footprint)
	_update_guide()

func _on_art_selected(index: int) -> void:
	_building_path = str(_art_selector.get_item_metadata(index))
	if _building_path.is_empty():
		_set_footprint(2)
		return
	_refresh_building_spec()

func _on_art_level_changed(_value: float) -> void:
	if not _building_path.is_empty():
		_refresh_building_spec()

func _refresh_building_spec() -> void:
	_building_spec = BuildingArt.describe(_building_path, int(_level_spinner.value))
	if _building_spec.is_empty():
		_end_placement()
		return
	_level_spinner.set_block_signals(true)
	_level_spinner.max_value = int(_building_spec["max_level"])
	_level_spinner.set_value_no_signal(float(_building_spec["level"]))
	_level_spinner.set_block_signals(false)
	_preview_size = _building_spec["footprint"]
	_footprint = 1 # Placement active; actual dimensions come from scene data.
	_update_guide()

func _end_placement() -> void:
	_footprint = 0
	_building_path = ""
	_building_spec.clear()
	if _art_selector:
		_art_selector.select(0)
	_preview.clear()
	_update_guide()

func _clear_markers() -> void:
	_grid_runtime.clear()
	if _art_container:
		for child in _art_container.get_children():
			child.queue_free()
	_update_guide()

func _update_status() -> void:
	if _status:
		_status.text = "TEST ONLY • choose a footprint or building" if _footprint == 0 else "TEST ONLY • %d×%d • tap to place a temporary preview" % [_preview_size.x, _preview_size.y]

func _update_guide() -> void:
	if not _guide:
		return
	_guide.occupied_by_island = _grid_runtime.occupancy_snapshot()
	_guide.preview = _preview
	_guide.placement_active = _footprint > 0
	_guide.preview_size = _preview_size
	_guide.preview_valid = _footprint > 0 and not _preview.is_empty() and _grid_runtime.can_set(
		"new_marker", _preview.get("island_id", ""), _preview.get("cell", Vector2i.ZERO),
		_preview_size)
	_guide.queue_redraw()
	_update_status()

func _point_from_screen(screen_point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_point

func _update_preview(screen_point: Vector2) -> void:
	if _footprint == 0:
		return
	var global_hit: Dictionary = _world_adapter.art_to_global(_point_from_screen(screen_point))
	_preview = {} if global_hit.is_empty() else _world_adapter.global_to_local(global_hit["cell"])
	_update_guide()

func _place_marker() -> void:
	if _footprint == 0 or _preview.is_empty():
		return
	var island_id: String = _preview["island_id"]
	var cell: Vector2i = _preview["cell"]
	var marker_id := "marker_%d" % _next_marker_id
	var art: Node2D = null
	if not _building_path.is_empty():
		art = BuildingArt.make_visual(_building_spec, Vector2(46, 23))
		if not art:
			return
	if not _grid_runtime.set_footprint(marker_id, island_id, cell, _preview_size):
		if art:
			art.free()
		return
	if art:
		for island: Dictionary in trial_islands:
			if island["id"] == island_id:
				art.position = Grids.cell_corner(island, cell + _preview_size)
				art.z_index = 4 + clampi(int(art.position.y / 40.0), 0, 90)
				_art_container.add_child(art)
				break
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
