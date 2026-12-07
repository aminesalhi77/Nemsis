extends Node2D
class_name WorldMap

@export_group("Grid Settings")
@export var map_radius: int = 5:
	set(value):
		map_radius = maxi(1, value)
		_regenerate_mountain_decor()
		queue_redraw()

@export var tile_width: float = 64.0:
	set(value):
		tile_width = maxf(8.0, value)
		queue_redraw()

@export var tile_height: float = 32.0:
	set(value):
		tile_height = maxf(4.0, value)
		queue_redraw()

@export_group("Mountain Border")
@export var mountain_border_thickness: int = 2:
	set(value):
		mountain_border_thickness = maxi(1, value)
		_regenerate_mountain_decor()
		queue_redraw()

@export var mountain_height: float = 46.0:
	set(value):
		mountain_height = value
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

@export_group("Camera Settings")
@export var zoom_speed: float = 0.1
@export var min_zoom: float = 0.5
@export var max_zoom: float = 3.0

var hovered_tile: Vector2i = Vector2i(-9999, -9999)
var has_hover: bool = false
var camera: Camera2D
var is_dragging: bool = false
var _mountain_data: Dictionary = {}

func _ready() -> void:
	_regenerate_mountain_decor()
	_setup_camera()
	queue_redraw()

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

# --- CAMERA CONTROLS ---
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom += Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.clamp(Vector2(min_zoom, min_zoom), Vector2(max_zoom, max_zoom))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom -= Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.clamp(Vector2(min_zoom, min_zoom), Vector2(max_zoom, max_zoom))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			is_dragging = event.pressed

	elif event is InputEventMouseMotion and is_dragging:
		camera.position -= event.relative / camera.zoom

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
				var rng = RandomNumberGenerator.new()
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
	
	# Painter's algorithm (back to front)
	for d in range(-2 * total_radius, 2 * total_radius + 1):
		for x in range(-total_radius, total_radius + 1):
			var y: int = d - x
			if abs(y) > total_radius:
				continue
			
			var cell: Vector2i = Vector2i(x, y)
			var max_dist: int = maxi(abs(x), abs(y))
			
			if max_dist <= map_radius:
				_draw_grass_tile(cell)
			elif _mountain_data.has(cell):
				_draw_mountain_tile(cell, _mountain_data[cell])

	if has_hover:
		_draw_hover_overlay(hovered_tile)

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
	
	var left_face: PackedVector2Array = PackedVector2Array([peak, left, bottom])
	draw_colored_polygon(left_face, mountain_left_face_color)
	
	var right_face: PackedVector2Array = PackedVector2Array([peak, bottom, right])
	draw_colored_polygon(right_face, mountain_right_face_color)
	
	draw_line(peak, bottom, mountain_peak_color.lerp(Color.BLACK, 0.4), 1.2)
	draw_line(peak, left, mountain_base_color.darkened(0.2), 1.0)
	draw_line(peak, right, mountain_base_color.darkened(0.3), 1.0)
	
	var tip_bottom: Vector2 = peak.lerp(bottom, 0.22)
	var tip_left: Vector2 = peak.lerp(left, 0.22)
	var tip_right: Vector2 = peak.lerp(right, 0.22)
	var peak_pts: PackedVector2Array = PackedVector2Array([peak, tip_left, tip_bottom, tip_right])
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
