extends Node2D
class_name WorldMap

const FLOATING_ISLAND_TEX_PATH: String = "res://Assets/Environment/FloatingIsland.png"
const MOUNTAIN_TILE_TEX_PATH: String = "res://Assets/Environment/MountainTile.png"
const WATERFALL_TEX_PATH: String = "res://Assets/Environment/Waterfall.png"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"
const PAUSE_MENU_SCENE_PATH: String = "res://Scenes/UI/PauseMenu.tscn"

@export_group("Grid Settings")
@export var map_radius: int = 5:
	set(value):
		map_radius = maxi(1, value)
		_regenerate_mountain_decor()
		_update_island_base_sprite()
		_update_camera_limits()
		queue_redraw()

@export var tile_width: float = 64.0:
	set(value):
		tile_width = maxf(8.0, value)
		_regenerate_mountain_decor()
		_update_island_base_sprite()
		_update_camera_limits()
		queue_redraw()

@export var tile_height: float = 32.0:
	set(value):
		tile_height = maxf(4.0, value)
		_regenerate_mountain_decor()
		_update_island_base_sprite()
		_update_camera_limits()
		queue_redraw()

@export_group("Environment Images")
@export var island_base_texture: Texture2D
@export var mountain_tile_texture: Texture2D
@export var show_subtle_grid_lines: bool = true

@export_group("Sanctuary Obstacles")
@export var min_starting_obstacles: int = 5
@export var max_starting_obstacles: int = 10

@export_group("Mountain Border")
@export var mountain_border_thickness: int = 2:
	set(value):
		mountain_border_thickness = maxi(1, value)
		_regenerate_mountain_decor()
		_update_island_base_sprite()
		_update_camera_limits()
		queue_redraw()

@export var mountain_height: float = 46.0:
	set(value):
		mountain_height = value
		_update_camera_limits()
		queue_redraw()

@export_group("Visuals & Colors")
@export var grass_color: Color = Color(0.29, 0.55, 0.23, 0.08)
@export var grass_alt_color: Color = Color(0.25, 0.48, 0.20, 0.14)
@export var grass_border_color: Color = Color(0.12, 0.30, 0.10, 0.28)
@export var hover_outline_color: Color = Color.WHITE
@export var hover_outline_width: float = 2.0
@export var hover_fill_color: Color = Color(1.0, 1.0, 1.0, 0.18)

@export var island_cliff_color: Color = Color("3b3129")
@export var island_cliff_shadow_color: Color = Color("241d18")
@export var shoreline_glow_color: Color = Color(0.32, 0.82, 1.0, 0.22)

@export_group("Camera Settings")
@export var zoom_speed: float = 0.1
@export var min_zoom: float = 0.5
@export var max_zoom: float = 3.0
@export var camera_bounds_margin: float = 220.0

var island_base_image: Sprite2D
var mountain_container: Node2D
var waterfall_container: Node2D
var pvp_scout_container: Node2D
var _black_key_material: ShaderMaterial

var hovered_tile: Vector2i = Vector2i(-9999, -9999)
var has_hover: bool = false
var camera: Camera2D
var background_layer: WorldBackground
var is_dragging: bool = false
var _mountain_data: Dictionary = {}
var style_score: int = 0

func _ready() -> void:
	_setup_environment_materials_and_nodes()
	_update_island_base_sprite()
	_regenerate_mountain_decor()
	_setup_edge_waterfalls()
	_setup_camera()
	_setup_background()
	_connect_style_score_signals()
	call_deferred("_initialize_sanctuary_entities")
	queue_redraw()

func _setup_environment_materials_and_nodes() -> void:
	if ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
		var shd: Shader = load(BLACK_KEY_SHADER_PATH) as Shader
		if shd:
			_black_key_material = ShaderMaterial.new()
			_black_key_material.shader = shd

	if not island_base_texture and ResourceLoader.exists(FLOATING_ISLAND_TEX_PATH):
		island_base_texture = load(FLOATING_ISLAND_TEX_PATH) as Texture2D
	if not mountain_tile_texture and ResourceLoader.exists(MOUNTAIN_TILE_TEX_PATH):
		mountain_tile_texture = load(MOUNTAIN_TILE_TEX_PATH) as Texture2D

	island_base_image = get_node_or_null("IslandBaseImage") as Sprite2D
	if not island_base_image:
		island_base_image = Sprite2D.new()
		island_base_image.name = "IslandBaseImage"
		add_child(island_base_image)
		move_child(island_base_image, 0)

	# Render IslandBaseImage strictly behind the isometric grid & buildings
	island_base_image.z_index = -50
	island_base_image.z_as_relative = false
	if _black_key_material:
		island_base_image.material = _black_key_material

	mountain_container = get_node_or_null("MountainContainer") as Node2D
	if not mountain_container:
		mountain_container = Node2D.new()
		mountain_container.name = "MountainContainer"
		add_child(mountain_container)
	mountain_container.y_sort_enabled = true

func _update_island_base_sprite() -> void:
	if not island_base_image:
		return
	if island_base_texture:
		island_base_image.texture = island_base_texture

	if not island_base_image.texture:
		return

	var total_radius: int = map_radius + mountain_border_thickness
	# Span the entire buildable + mountain border diamond footprint, plus outer cliff overhang
	var grid_span_width: float = float(2 * total_radius + 2) * tile_width
	var desired_width: float = grid_span_width * 1.24
	var tex_w: float = maxf(1.0, float(island_base_image.texture.get_width()))
	var s: float = desired_width / tex_w
	island_base_image.scale = Vector2(s, s)
	# Align the grassy plateau diamond centered with slight downward offset for the hanging cliff depth
	island_base_image.position = Vector2(0.0, float(total_radius) * tile_height * 0.22)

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
	var bottom_y: float = float(total_radius + 1) * tile_height + 240.0 + camera_bounds_margin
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

# --- CAMERA & PAUSE CONTROLS ---
func _open_pause_menu() -> void:
	if get_node_or_null("PauseMenu"):
		return
	var scene: PackedScene = load(PAUSE_MENU_SCENE_PATH) as PackedScene
	if scene:
		var pause_menu: CanvasLayer = scene.instantiate() as CanvasLayer
		pause_menu.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
		add_child(pause_menu)
		get_tree().paused = true

func _notify_hud_panning(panning: bool) -> void:
	var hud: Node = get_node_or_null("CanvasLayer")
	if hud and hud.has_method("set_map_panning_active"):
		hud.set_map_panning_active(panning)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_open_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom += Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.clamp(Vector2(min_zoom, min_zoom), Vector2(max_zoom, max_zoom))
			_clamp_camera_position()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom -= Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.clamp(Vector2(min_zoom, min_zoom), Vector2(max_zoom, max_zoom))
			_clamp_camera_position()
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			is_dragging = event.pressed
			_notify_hud_panning(is_dragging)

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

# --- MOUNTAIN RING SPRITE GENERATION ---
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

				_mountain_data[Vector2i(x, y)] = {
					"scale_mult": rng.randf_range(0.88, 1.24),
					"flip_h": rng.randf() < 0.5
				}

	_rebuild_mountain_sprites()

func _rebuild_mountain_sprites() -> void:
	if not mountain_container:
		return

	for child in mountain_container.get_children():
		child.queue_free()

	if not mountain_tile_texture:
		return

	var tex_w: float = maxf(1.0, float(mountain_tile_texture.get_width()))
	var base_tile_scale: float = (tile_width * 1.65) / tex_w

	for cell in _mountain_data.keys():
		var m_info: Dictionary = _mountain_data[cell]
		var m_sprite := Sprite2D.new()
		m_sprite.name = "Mountain_%d_%d" % [cell.x, cell.y]
		m_sprite.texture = mountain_tile_texture
		if _black_key_material:
			m_sprite.material = _black_key_material

		var s: float = base_tile_scale * float(m_info.get("scale_mult", 1.0))
		m_sprite.scale = Vector2(s, s)
		m_sprite.flip_h = bool(m_info.get("flip_h", false))
		var world_center: Vector2 = map_to_world(cell)
		# Anchor mountain base cleanly onto its isometric border tile
		m_sprite.position = world_center + Vector2(0.0, -tile_height * 0.42)
		m_sprite.z_index = cell.x + cell.y
		mountain_container.add_child(m_sprite)

# --- TASK 5: 4 ANIMATED MAP EDGE WATERFALLS (AnimatedSprite2D Loop) ---
func _setup_edge_waterfalls() -> void:
	if not waterfall_container:
		waterfall_container = get_node_or_null("WaterfallContainer") as Node2D
		if not waterfall_container:
			waterfall_container = Node2D.new()
			waterfall_container.name = "WaterfallContainer"
			add_child(waterfall_container)

	for child in waterfall_container.get_children():
		child.queue_free()

	if not ResourceLoader.exists(WATERFALL_TEX_PATH):
		return

	var sheet: Texture2D = load(WATERFALL_TEX_PATH) as Texture2D
	if not sheet:
		return

	var frames := SpriteFrames.new()
	frames.add_animation("cascade")
	frames.set_animation_loop("cascade", true)
	frames.set_animation_speed("cascade", 7.5)

	var frame_w: float = float(sheet.get_width()) / 4.0
	var frame_h: float = float(sheet.get_height())
	for col in range(4):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(col * frame_w, 0.0, frame_w, frame_h)
		frames.add_frame("cascade", atlas)

	var r_edge: int = map_radius + mountain_border_thickness
	# Place 4 waterfalls along the lower-left and lower-right visible cliff rims tumbling into the abyss!
	var rim_placements: Array[Dictionary] = [
		{"cell": Vector2i(r_edge, 2), "flip": false, "offset": Vector2(22.0, 95.0)},
		{"cell": Vector2i(2, r_edge), "flip": true, "offset": Vector2(-22.0, 95.0)},
		{"cell": Vector2i(r_edge, -4), "flip": false, "offset": Vector2(26.0, 88.0)},
		{"cell": Vector2i(-4, r_edge), "flip": true, "offset": Vector2(-26.0, 88.0)}
	]

	var desired_h: float = 225.0
	var wf_scale: float = desired_h / maxf(1.0, frame_h)

	for i in range(rim_placements.size()):
		var cfg: Dictionary = rim_placements[i]
		var wf := AnimatedSprite2D.new()
		wf.name = "EdgeWaterfall_%d" % (i + 1)
		wf.sprite_frames = frames
		wf.animation = "cascade"
		wf.flip_h = bool(cfg["flip"])
		wf.scale = Vector2(wf_scale, wf_scale)
		wf.position = map_to_world(cfg["cell"]) + (cfg["offset"] as Vector2)
		wf.z_index = -45 # Below buildable plateau buildings, cascading off the floating island cliff
		wf.z_as_relative = false
		if _black_key_material:
			wf.material = _black_key_material
		waterfall_container.add_child(wf)
		wf.play("cascade")
		wf.frame = i % 4

# --- TASK 17: SIMULATED PVP BASE SCOUTING MODE ---
func enter_pvp_scout_mode(rival_name: String, rival_buildings: Array[Dictionary]) -> void:
	exit_pvp_scout_mode(false)

	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if bm:
		bm.visible = false
	if mountain_container:
		mountain_container.modulate = Color(1.0, 0.86, 0.88, 1.0)

	pvp_scout_container = Node2D.new()
	pvp_scout_container.name = "PvPScoutContainer"
	pvp_scout_container.y_sort_enabled = true
	add_child(pvp_scout_container)

	for b_info in rival_buildings:
		var scene_name: String = str(b_info.get("scene", "GoldMine"))
		var cell: Vector2i = b_info.get("cell", Vector2i.ZERO)
		var scene_path: String = "res://Scenes/Buildings/%s.tscn" % scene_name
		if ResourceLoader.exists(scene_path):
			var p_scn: PackedScene = load(scene_path) as PackedScene
			if p_scn:
				var inst: Node2D = p_scn.instantiate() as Node2D
				# Prevent rival temporary buildings from registering into player's GameManager economy!
				inst.set_script(null)
				inst.position = map_to_world(cell)
				inst.z_index = cell.x + cell.y + 4
				var tag := Label.new()
				tag.text = "[%s] %s Lv.%d" % [rival_name, scene_name, int(b_info.get("level", 2))]
				tag.position = Vector2(-75.0, -78.0)
				tag.add_theme_font_size_override("font_size", 12)
				tag.add_theme_color_override("font_color", Color("ff8c8c"))
				tag.add_theme_color_override("font_shadow_color", Color.BLACK)
				tag.add_theme_constant_override("shadow_offset_x", 1)
				tag.add_theme_constant_override("shadow_offset_y", 1)
				inst.add_child(tag)
				pvp_scout_container.add_child(inst)

	if camera:
		camera.position = Vector2.ZERO

func exit_pvp_scout_mode(restore_tint: bool = true) -> void:
	if pvp_scout_container and is_instance_valid(pvp_scout_container):
		pvp_scout_container.queue_free()
		pvp_scout_container = null
	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if bm:
		bm.visible = true
	if restore_tint and mountain_container:
		mountain_container.modulate = Color.WHITE

func _draw() -> void:
	var total_radius: int = map_radius + mountain_border_thickness

	# Procedural island foundation disabled — replaced by IslandBaseImage Sprite2D!
	# _draw_island_foundation(total_radius)

	if show_subtle_grid_lines:
		for d in range(-2 * map_radius, 2 * map_radius + 1):
			for x in range(-map_radius, map_radius + 1):
				var y: int = d - x
				if abs(y) > map_radius:
					continue
				_draw_grass_tile(Vector2i(x, y))

	if has_hover:
		_draw_hover_overlay(hovered_tile)

# Commented out procedural foundation per image-based WorldMap overhaul:
# func _draw_island_foundation(total_radius: int) -> void:
# 	var r: float = float(total_radius) + 0.55
# 	var top_pt := Vector2(0.0, -2.0 * r * (tile_height * 0.5))
# 	var right_pt := Vector2(2.0 * r * (tile_width * 0.5), 0.0)
# 	var bottom_pt := Vector2(0.0, 2.0 * r * (tile_height * 0.5))
# 	var left_pt := Vector2(-2.0 * r * (tile_width * 0.5), 0.0)
# 	draw_colored_polygon(PackedVector2Array([top_pt, right_pt, bottom_pt, left_pt]), shoreline_glow_color)

func _draw_grass_tile(cell: Vector2i) -> void:
	var center: Vector2 = map_to_world(cell)
	var pts: PackedVector2Array = _get_diamond_points(center)

	var col: Color = grass_color if ((cell.x + cell.y) % 2 == 0) else grass_alt_color
	if col.a > 0.0:
		draw_colored_polygon(pts, col)

	if grass_border_color.a > 0.0:
		var outline_pts: PackedVector2Array = pts.duplicate()
		outline_pts.append(pts[0])
		draw_polyline(outline_pts, grass_border_color, 1.0)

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
