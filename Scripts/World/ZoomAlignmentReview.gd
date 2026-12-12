extends Node2D
## Isolated visual review only. Amber cells are uncertain samples, NOT blocked
## or confirmed invalid. This scene never performs placement or modifies saves.
const Layout = preload("res://Scripts/World/FloatingIslandLayout.gd")
const Backdrop = preload("res://Scripts/World/FloatingSpaceBackdrop.gd")
const TileRenderer = preload("res://Scripts/World/ZoomTilePreviewRenderer.gd")
const ART: Texture2D = preload("res://Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Alpha_Draft.png")
const OLD_ART: Texture2D = preload("res://Assets/Environment/FloatingIslands/Islands_Upscaled_Defringed.png")
const CLEANED_ART: Texture2D = preload("res://Assets/Environment/Source/FloatingIslands/Zoom_Composite_2x_Defringed_Draft.png")
const SPACE: Texture2D = preload("res://Assets/Environment/Source/FloatingIslands/Fantasy_Space_Selected.png")
const PORTAL: Texture2D = preload("res://Assets/Environment/Portal_Vortex.png")
const PORTAL_SHADER: Shader = preload("res://Scripts/Shaders/GroundedPortal.gdshader")
const REVIEW_PATH := "res://Assets/Environment/Source/FloatingIslands/Zoom_Alignment_Review.json"

var _transform: Transform2D
var _warnings: Dictionary = {}
var _data_ready: bool = false
var _camera: Camera2D
var _space: Node2D
var _single_art: Sprite2D
var _old_art: Node2D
var _old_mode: bool = false
var _tile_renderer: Variant
var _status: Label
var _tiled_mode: bool = false
var _cleaned_mode: bool = false
var _contrast: ColorRect
var _contrast_mode: int = 0
var _show_grid: bool = true
var _mouse_art_position := Vector2(-10000, -10000)

func _ready() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(REVIEW_PATH))
	if not data is Dictionary or not data.has("matrix") or not data.has("flagged"):
		push_error("Zoom review data missing; do not infer placement validity")
		return
	var rows: Array = data["matrix"]
	if rows.size() != 2 or rows[0].size() != 3 or rows[1].size() != 3:
		push_error("Zoom review transform is invalid")
		return
	_transform = Transform2D(Vector2(float(rows[0][0]), float(rows[1][0])), Vector2(float(rows[0][1]), float(rows[1][1])), Vector2(float(rows[0][2]), float(rows[1][2])))
	_warnings = data["flagged"]
	_data_ready = true
	var background_layer := CanvasLayer.new()
	background_layer.layer = -100
	_contrast = ColorRect.new()
	_contrast.color = Color.WHITE
	_contrast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contrast.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background_layer.add_child(_contrast)
	add_child(background_layer)
	_contrast.hide()
	var space := Backdrop.new()
	_space = space
	space.field_size = Vector2(2048, 2048)
	space.atmosphere_texture = SPACE
	space.extra_space_life = true
	space.z_index = -55
	add_child(space)
	var islands := Sprite2D.new()
	_single_art = islands
	islands.texture = ART
	islands.centered = false
	islands.scale = Vector2(0.5, 0.5)
	islands.z_index = -50
	add_child(islands)
	# Display live artwork in the candidate coordinate space using the same
	# provisional transform as the grid; this is not the actual live camera.
	_old_art = Node2D.new()
	_old_art.transform = _transform
	_old_art.z_index = -50
	var old_sprite := Sprite2D.new()
	old_sprite.texture = OLD_ART
	old_sprite.centered = false
	old_sprite.scale = Vector2(0.5, 0.5)
	_old_art.add_child(old_sprite)
	add_child(_old_art)
	_old_art.visible = false
	var portal := Sprite2D.new()
	portal.texture = PORTAL
	portal.position = _transform * Vector2(949, 111)
	portal.scale = Vector2(0.25 * 1.9357, 0.29 * 2.0436)
	portal.z_index = -49
	var portal_material := ShaderMaterial.new()
	portal_material.shader = PORTAL_SHADER
	portal.material = portal_material
	add_child(portal)
	var camera := Camera2D.new()
	_camera = camera
	camera.position = Vector2(1024, 1024)
	camera.zoom = Vector2(0.5, 0.5)
	add_child(camera)
	camera.make_current()
	_tile_renderer = TileRenderer.new()
	_tile_renderer.z_index = -50
	_tile_renderer.configure(_camera)
	add_child(_tile_renderer)
	_tile_renderer.visible = false
	_tile_renderer.set_process(false)
	var overlay := CanvasLayer.new()
	var legend := Label.new()
	legend.text = "ART REVIEW ONLY | Green/amber: candidate samples, NOT placement validity | G: grid | B: background\nO: old/candidate art | E: edge draft | T: candidate tiles | 1/2/3: zoom | Wheel: zoom | Arrows: pan"
	legend.position = Vector2(16, 16)
	legend.add_theme_color_override("font_color", Color.WHITE)
	legend.add_theme_color_override("font_shadow_color", Color.BLACK)
	legend.add_theme_constant_override("shadow_offset_x", 2)
	legend.add_theme_constant_override("shadow_offset_y", 2)
	overlay.add_child(legend)
	_status = Label.new()
	_status.position = Vector2(16, 64)
	_status.add_theme_color_override("font_color", Color.WHITE)
	_status.add_theme_color_override("font_shadow_color", Color.BLACK)
	_status.add_theme_constant_override("shadow_offset_x", 2)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	overlay.add_child(_status)
	add_child(overlay)
	queue_redraw()

func _process(_delta: float) -> void:
	if not _status:
		return
	if _tiled_mode and _tile_renderer:
		_status.text = "Original tiled preview | LOD %d | load failures %d | reduced detail %s | zoom %.2f | full images loaded; not a memory test" % [_tile_renderer.current_level, _tile_renderer.failed_tiles, str(_tile_renderer.quality_degraded), _camera.zoom.x]
	elif _old_mode:
		_status.text = "OLD LIVE ART reprojected | Grid warnings describe candidate only | zoom %.2f" % _camera.zoom.x
	else:
		_status.text = "Full-image preview: %s | E: compare edges | T: original tiles | zoom %.2f | Not placement validation" % ["CLEANUP CANDIDATE" if _cleaned_mode else "ORIGINAL ALPHA DRAFT", _camera.zoom.x]

func _draw() -> void:
	if not _data_ready or not _show_grid:
		return
	for island: Dictionary in Layout.grids():
		var id: String = island["id"]
		var size: Vector2i = island["size"]
		var origin: Vector2 = island["origin"]
		var ax: Vector2 = island["axis_x"]
		var ay: Vector2 = island["axis_y"]
		var warnings: Array = _warnings.get(id, [])
		for x in range(size.x):
			for y in range(size.y):
				var corner := origin + ax * float(x) + ay * float(y)
				var polygon := PackedVector2Array([_transform * corner, _transform * (corner + ax), _transform * (corner + ax + ay), _transform * (corner + ay)])
				var warning: bool = warnings.has([x, y])
				draw_colored_polygon(polygon, Color(1.0, 0.57, 0.05, 0.30) if warning else Color(0.10, 1.0, 0.55, 0.13))
				polygon.append(polygon[0])
				draw_polyline(polygon, Color(1.0, 0.72, 0.15, 0.9) if warning else Color(0.4, 1.0, 0.72, 0.6), 1.5, true)
	_draw_footprint_guide()

func _draw_footprint_guide() -> void:
	# Only shows the island rectangle boundary; ignores buildings, occupancy,
	# art and real placement logic. It is not a building or a save operation.
	var original: Vector2 = _transform.affine_inverse() * _mouse_art_position
	for island: Dictionary in Layout.grids():
		var origin: Vector2 = island["origin"]
		var ax: Vector2 = island["axis_x"]
		var ay: Vector2 = island["axis_y"]
		var delta: Vector2 = original - origin
		var det: float = ax.cross(ay)
		if absf(det) < 0.001:
			continue
		var x := floori(delta.cross(ay) / det)
		var y := floori(ax.cross(delta) / det)
		var size: Vector2i = island["size"]
		if x < 0 or y < 0 or x >= size.x or y >= size.y:
			continue
		var corner := origin + ax * float(x) + ay * float(y)
		var outline := PackedVector2Array([_transform * corner, _transform * (corner + ax * 4.0), _transform * (corner + (ax + ay) * 4.0), _transform * (corner + ay * 4.0), _transform * corner])
		var inside := x + 4 <= size.x and y + 4 <= size.y
		draw_polyline(outline, Color(0.85, 0.93, 1.0, 0.95) if inside else Color(1.0, 0.3, 0.2, 0.95), 3.5, true)
		return

func _unhandled_input(event: InputEvent) -> void:
	if not _camera:
		return
	if event is InputEventMouseMotion:
		_mouse_art_position = get_global_mouse_position()
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_camera.zoom = Vector2.ONE * minf(6.0, _camera.zoom.x * 1.15)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_camera.zoom = Vector2.ONE * maxf(0.35, _camera.zoom.x / 1.15)
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_T:
				_tiled_mode = not _tiled_mode
				_old_mode = false
				_old_art.visible = false
				_single_art.visible = not _tiled_mode
				_tile_renderer.visible = _tiled_mode
				_tile_renderer.set_process(_tiled_mode)
				if _tiled_mode:
					_tile_renderer._refresh_view()
				else:
					_tile_renderer._clear_tiles()
			KEY_E:
				_cleaned_mode = not _cleaned_mode
				_old_mode = false
				_old_art.visible = false
				_single_art.visible = true
				_single_art.texture = CLEANED_ART if _cleaned_mode else ART
				if _tiled_mode:
					_tiled_mode = false
					_single_art.visible = true
					_tile_renderer.visible = false
					_tile_renderer.set_process(false)
					_tile_renderer._clear_tiles()
			KEY_O:
				_old_mode = not _old_mode
				if _tiled_mode:
					_tiled_mode = false
					_tile_renderer.visible = false
					_tile_renderer.set_process(false)
					_tile_renderer._clear_tiles()
				_old_art.visible = _old_mode
				_single_art.visible = not _old_mode
			KEY_G:
				_show_grid = not _show_grid
				queue_redraw()
			KEY_B:
				_contrast_mode = (_contrast_mode + 1) % 4
				_space.visible = _contrast_mode == 0
				_contrast.visible = _contrast_mode != 0
				if _contrast_mode == 1:
					_contrast.color = Color.WHITE
				elif _contrast_mode == 2:
					_contrast.color = Color(0.5, 0.5, 0.5)
				elif _contrast_mode == 3:
					_contrast.color = Color(0.7, 0.05, 0.5)
			KEY_1: _camera.zoom = Vector2.ONE
			KEY_2: _camera.zoom = Vector2.ONE * 3.0
			KEY_3: _camera.zoom = Vector2.ONE * 6.0
			KEY_LEFT: _camera.position.x -= 100.0
			KEY_RIGHT: _camera.position.x += 100.0
			KEY_UP: _camera.position.y -= 100.0
			KEY_DOWN: _camera.position.y += 100.0
