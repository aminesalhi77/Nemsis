extends Node2D
class_name WorldMap

@export_group("Grid Settings")
@export var map_radius: int = 5:
	set(value):
		map_radius = maxi(1, value)
		_regenerate_mountain_decor()
		_update_camera_limits()
		queue_redraw()

@export var tile_width: float = 64.0:
	set(value):
		tile_width = maxf(8.0, value)
		_update_camera_limits()
		queue_redraw()

@export var tile_height: float = 32.0:
	set(value):
		tile_height = maxf(4.0, value)
		_update_camera_limits()
		queue_redraw()

@export_group("Sanctuary Obstacles")
@export var min_starting_obstacles: int = 5
@export var max_starting_obstacles: int = 10

@export_group("Mountain Border")
@export var mountain_border_thickness: int = 2:
	set(value):
		mountain_border_thickness = maxi(1, value)
		_regenerate_mountain_decor()
		_update_camera_limits()
		queue_redraw()

@export var mountain_height: float = 46.0:
	set(value):
		mountain_height = value
		_update_camera_limits()
		queue_redraw()

@export_group("Visuals & Colors")
@export var grass_color: Color = Color("4b8b3b")
@export var grass_alt_color: Color = Color("447f35")
@export var grass_border_color: Color = Color(0.2, 0.45, 0.15, 0.35)
@export var hover_outline_color: Color = Color.WHITE
@export var hover_outline_width: float = 2.0
@export var hover_fill_color: Color = Color(1.0, 1.0, 1.0, 0.18)

@export var mountain_base_color: Color = Color("685646")
@export var mountain_left_face_color: Color = Color("7a6755")
@export var mountain_right_face_color: Color = Color("574637")
@export var mountain_peak_color: Color = Color("a69482")

@export var island_cliff_color: Color = Color("3b3129")
@export var island_cliff_shadow_color: Color = Color("241d18")
@export var shoreline_glow_color: Color = Color(0.32, 0.82, 1.0, 0.22)

@export_group("Camera Settings")
@export var zoom_speed: float = 0.1
@export var min_zoom: float = 0.5
@export var max_zoom: float = 3.0
@export var camera_bounds_margin: float = 220.0

var hovered_tile: Vector2i = Vector2i(-9999, -9999)
var has_hover: bool = false
var camera: Camera2D
var background_layer: WorldBackground
var is_dragging: bool = false
var _mountain_data: Dictionary = {}
var style_score: int = 0

func _ready() -> void:
	_regenerate_mountain_decor()
	_setup_camera()
	_setup_background()
	_connect_style_score_signals()
	call_deferred("_initialize_sanctuary_entities")
	queue_redraw()

func _connect_style_score_signals() -> void:
	if not GameManager.buildings_updated.is_connected(recalculate_style_score):
		GameManager.buildings_updated.connect(recalculate_style_score)
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if bm and not bm.grid_entities_changed.is_connected(recalculate_style_score):
		bm.grid_entities_changed.connect(recalculate_style_score)

func _initialize_sanctuary_entities() -> void:
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if GameManager.has_restored_world_once:
		if bm:
			bm.restore_saved_world(GameManager.saved_buildings_snapshot, GameManager.saved_obstacles_snapshot)
	else:
		_spawn_initial_obstacles()
		GameManager.sync_placed_buildings_snapshot()
	recalculate_style_score()

func _spawn_initial_obstacles() -> void:
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if not bm:
		return

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var count: int = rng.randi_range(min_starting_obstacles, max_starting_obstacles)

	var candidate_cells: Array[Vector2i] = []
	for x in range(-map_radius, map_radius + 1):
		for y in range(-map_radius, map_radius + 1):
			# Keep the central 4x4 sanctuary plaza clear so the player can always place a Town Hall immediately
			if abs(x) <= 2 and abs(y) <= 2:
				continue
			var cell := Vector2i(x, y)
			if not bm.placed_buildings.has(cell):
				candidate_cells.append(cell)

	candidate_cells.shuffle()
	var spawned: int = 0
	for cell in candidate_cells:
		if spawned >= count:
			break
		var obs := Obstacle.new()
		obs.name = "Obstacle_%d_%d" % [cell.x, cell.y]
		obs.obstacle_type = Obstacle.ObstacleType.ROCK if (rng.randf() < 0.5) else Obstacle.ObstacleType.TREE
		obs.clear_cost = 50
		if bm.register_obstacle(obs, cell):
			spawned += 1

func recalculate_style_score() -> int:
	# Style Score rewards building variety + Cosmetic Decorations (Statues/Fountains):
	var unique_types: Dictionary = {}
	var deco_and_level_bonus: int = 0

	for b in GameManager.placed_buildings:
		if is_instance_valid(b) and not b.is_ghost:
			var type_key: String = b.building_name.to_lower().replace(" ", "")
			if b.is_decoration:
				deco_and_level_bonus += maxi(15, b.style_bonus)
			else:
				unique_types[type_key] = true
			if b.current_level > 1:
				deco_and_level_bonus += (b.current_level - 1) * 3

	style_score = (unique_types.size() * 10) + deco_and_level_bonus
	GameManager.set_style_score(style_score)
	return style_score

func _setup_camera() -> void:
	camera = get_node_or_null("Camera2D") as Camera2D
	if not camera:
		camera = Camera2D.new()
		camera.name = "Camera2D"
		add_child(camera)

	camera.enabled = true
	camera.position = Vector2.ZERO
	camera.zoom = Vector2(1.2, 1.2)
	camera.make_current()
	_update_camera_limits()
	_clamp_camera_position()

func _setup_background() -> void:
	background_layer = get_node_or_null("WorldBackground") as WorldBackground
	if not background_layer:
		background_layer = WorldBackground.new()
		background_layer.name = "WorldBackground"
		add_child(background_layer)
	background_layer.set_camera(camera)

func get_map_world_bounds() -> Rect2:
	var total_radius: int = map_radius + mountain_border_thickness
	var half_x: float = float(total_radius + 1) * tile_width + camera_bounds_margin
	var top_y: float = -float(total_radius + 1) * tile_height - (mountain_height * 2.0) - camera_bounds_margin
	var bottom_y: float = float(total_radius + 1) * tile_height + 120.0 + camera_bounds_margin
	return Rect2(Vector2(-half_x, top_y), Vector2(half_x * 2.0, bottom_y - top_y))

func _update_camera_limits() -> void:
	if not camera:
		return
	var bounds: Rect2 = get_map_world_bounds()
	camera.limit_left = int(floor(bounds.position.x))
	camera.limit_right = int(ceil(bounds.end.x))
	camera.limit_top = int(floor(bounds.position.y))
	camera.limit_bottom = int(ceil(bounds.end.y))

func _clamp_camera_position() -> void:
	if not camera:
		return

	var bounds: Rect2 = get_map_world_bounds()
	var vp: Viewport = get_viewport()
	var half_view: Vector2 = Vector2.ZERO
	if vp:
		half_view = (vp.get_visible_rect().size * 0.5) / camera.zoom

	var min_x: float = bounds.position.x + half_view.x
	var max_x: float = bounds.end.x - half_view.x
	var min_y: float = bounds.position.y + half_view.y
	var max_y: float = bounds.end.y - half_view.y

	if min_x > max_x:
		camera.position.x = bounds.get_center().x
	else:
		camera.position.x = clampf(camera.position.x, min_x, max_x)

	if min_y > max_y:
		camera.position.y = bounds.get_center().y
	else:
		camera.position.y = clampf(camera.position.y, min_y, max_y)

# --- CAMERA CONTROLS ---
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom += Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.clamp(Vector2(min_zoom, min_zoom), Vector2(max_zoom, max_zoom))
			_clamp_camera_position()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom -= Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.clamp(Vector2(min_zoom, min_zoom), Vector2(max_zoom, max_zoom))
			_clamp_camera_position()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			is_dragging = event.pressed

	elif event is InputEventMouseMotion and is_dragging:
		camera.position -= event.relative / camera.zoom
		_clamp_camera_position()

# --- MAP LOGIC ---
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mouse_local: Vector2 = get_local_mouse_position()
		var grid_pos: Vector2i = world_to_map(mouse_local)
		var is_inside_grass: bool = (abs(grid_pos.x) <= map_radius and abs(grid_pos.y) <= map_radius)

		if is_inside_grass:
			if not has_hover or hovered_tile != grid_pos:
				hovered_tile = grid_pos
				has_hover = true
				queue_redraw()
		else:
			if has_hover:
				has_hover = false
				queue_redraw()

func map_to_world(grid: Vector2i) -> Vector2:
	return Vector2((grid.x - grid.y) * (tile_width * 0.5), (grid.x + grid.y) * (tile_height * 0.5))

func world_to_map(world_pos: Vector2) -> Vector2i:
	var half_w: float = tile_width * 0.5
	var half_h: float = tile_height * 0.5
	var gx: float = (world_pos.x / half_w + world_pos.y / half_h) * 0.5
	var gy: float = (world_pos.y / half_h - world_pos.x / half_w) * 0.5
	return Vector2i(int(floor(gx)), int(floor(gy)))

# --- MOUNTAIN GENERATION ---
func _regenerate_mountain_decor() -> void:
	_mountain_data.clear()
	var total_radius: int = map_radius + mountain_border_thickness

	for y in range(-total_radius, total_radius + 1):
		for x in range(-total_radius, total_radius + 1):
			var max_dist: int = maxi(abs(x), abs(y))
			if max_dist > map_radius:
				var seed_val: int = (x * 73856093) ^ (y * 19349663)
				var rng := RandomNumberGenerator.new()
				rng.seed = seed_val

				if max_dist == total_radius and rng.randf() < 0.28:
					continue

				var h_variation: float = rng.randf_range(0.75, 1.35)
				var peak_ox: float = rng.randf_range(-tile_width * 0.15, tile_width * 0.15)
				var peak_oy: float = rng.randf_range(-tile_height * 0.2, tile_height * 0.2)
				var layer_depth: float = float(max_dist - map_radius)

				_mountain_data[Vector2i(x, y)] = {
					"height": mountain_height * h_variation * (1.0 + layer_depth * 0.15),
					"peak_offset": Vector2(peak_ox, peak_oy)
				}

func _draw() -> void:
	var total_radius: int = map_radius + mountain_border_thickness

	_draw_island_foundation(total_radius)

	for d in range(-2 * total_radius, 2 * total_radius + 1):
		for x in range(-total_radius, total_radius + 1):
			var y: int = d - x
			if abs(y) > total_radius:
				continue

			var cell := Vector2i(x, y)
			var max_dist: int = maxi(abs(x), abs(y))

			if max_dist <= map_radius:
				_draw_grass_tile(cell)
			elif _mountain_data.has(cell):
				_draw_mountain_tile(cell, _mountain_data[cell])

	if has_hover:
		_draw_hover_overlay(hovered_tile)

func _draw_island_foundation(total_radius: int) -> void:
	var r: float = float(total_radius) + 0.55
	var top_pt := Vector2(0.0, -2.0 * r * (tile_height * 0.5))
	var right_pt := Vector2(2.0 * r * (tile_width * 0.5), 0.0)
	var bottom_pt := Vector2(0.0, 2.0 * r * (tile_height * 0.5))
	var left_pt := Vector2(-2.0 * r * (tile_width * 0.5), 0.0)

	var glow_scale: float = 1.045
	var glow_pts := PackedVector2Array([
		top_pt * glow_scale + Vector2(0.0, 24.0),
		right_pt * glow_scale + Vector2(0.0, 24.0),
		bottom_pt * glow_scale + Vector2(0.0, 62.0),
		left_pt * glow_scale + Vector2(0.0, 24.0)
	])
	draw_colored_polygon(glow_pts, shoreline_glow_color)

	var cliff_depth: float = 58.0
	var left_cliff := PackedVector2Array([
		left_pt,
		bottom_pt,
		bottom_pt + Vector2(0.0, cliff_depth),
		left_pt + Vector2(36.0, cliff_depth * 0.65)
	])
	draw_colored_polygon(left_cliff, island_cliff_color)

	var right_cliff := PackedVector2Array([
		bottom_pt,
		right_pt,
		right_pt + Vector2(-36.0, cliff_depth * 0.65),
		bottom_pt + Vector2(0.0, cliff_depth)
	])
	draw_colored_polygon(right_cliff, island_cliff_shadow_color)

func _draw_grass_tile(cell: Vector2i) -> void:
	var center: Vector2 = map_to_world(cell)
	var pts: PackedVector2Array = _get_diamond_points(center)

	var col: Color = grass_color if ((cell.x + cell.y) % 2 == 0) else grass_alt_color
	draw_colored_polygon(pts, col)

	if grass_border_color.a > 0.0:
		var outline_pts: PackedVector2Array = pts.duplicate()
		outline_pts.append(pts[0])
		draw_polyline(outline_pts, grass_border_color, 1.0)

func _draw_mountain_tile(cell: Vector2i, data: Dictionary) -> void:
	var center: Vector2 = map_to_world(cell)
	var base_pts: PackedVector2Array = _get_diamond_points(center)
	var right: Vector2 = base_pts[1]
	var bottom: Vector2 = base_pts[2]
	var left: Vector2 = base_pts[3]

	var peak_h: float = data["height"]
	var peak_offset: Vector2 = data["peak_offset"]
	var peak: Vector2 = center + Vector2(0.0, -peak_h) + peak_offset

	draw_colored_polygon(base_pts, mountain_base_color)

	var left_face := PackedVector2Array([peak, left, bottom])
	draw_colored_polygon(left_face, mountain_left_face_color)

	var right_face := PackedVector2Array([peak, bottom, right])
	draw_colored_polygon(right_face, mountain_right_face_color)

	draw_line(peak, bottom, mountain_peak_color.lerp(Color.BLACK, 0.4), 1.2)
	draw_line(peak, left, mountain_base_color.darkened(0.2), 1.0)
	draw_line(peak, right, mountain_base_color.darkened(0.3), 1.0)

	var tip_bottom: Vector2 = peak.lerp(bottom, 0.22)
	var tip_left: Vector2 = peak.lerp(left, 0.22)
	var tip_right: Vector2 = peak.lerp(right, 0.22)
	var peak_pts := PackedVector2Array([peak, tip_left, tip_bottom, tip_right])
	draw_colored_polygon(peak_pts, mountain_peak_color)

func _draw_hover_overlay(cell: Vector2i) -> void:
	var center: Vector2 = map_to_world(cell)
	var pts: PackedVector2Array = _get_diamond_points(center)

	if hover_fill_color.a > 0.0:
		draw_colored_polygon(pts, hover_fill_color)

	var outline_pts: PackedVector2Array = pts.duplicate()
	outline_pts.append(pts[0])
	draw_polyline(outline_pts, hover_outline_color, hover_outline_width, true)

func _get_diamond_points(center: Vector2) -> PackedVector2Array:
	var half_w: float = tile_width * 0.5
	var half_h: float = tile_height * 0.5
	return PackedVector2Array([
		Vector2(center.x, center.y - half_h),
		Vector2(center.x + half_w, center.y),
		Vector2(center.x, center.y + half_h),
		Vector2(center.x - half_w, center.y)
	])
