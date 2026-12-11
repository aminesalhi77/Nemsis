extends Node2D
class_name WorldMap

const FLOATING_ISLAND_TEX_PATH: String = "res://Assets/Environment/NewLushIsland.png"
const FLOATING_ISLAND_FALLBACK_PATH: String = "res://Assets/Environment/FloatingIsland.png"
const BLACK_KEY_SHADER_PATH: String = "res://Scripts/Shaders/BlackKeyAlpha.gdshader"
const EdgeDecor = preload("res://Scripts/UI/IslandEdgeDecor.gd")
# Measured flat-grass footprint in the 1254px CoC island source, excluding cliffs.
const GRASS_CENTER := Vector2(683.0, 365.0)
const GRASS_HALF_SIZE := Vector2(444.0, 273.0)

const PAUSE_MENU_SCENE_PATH: String = "res://Scenes/UI/PauseMenu.tscn"

@export_group("Grid Settings")
@export var map_radius: int = 13:
	set(value):
		map_radius = maxi(1, value)
		_update_island_base_sprite()
		_update_camera_limits()
		queue_redraw()

@export var tile_width: float = 64.0:
	set(value):
		tile_width = maxf(8.0, value)
		_update_island_base_sprite()
		_update_camera_limits()
		queue_redraw()

@export var tile_height: float = 64.0 * 380.0 / 552.0:
	set(value):
		tile_height = maxf(4.0, value)
		_update_island_base_sprite()
		_update_camera_limits()
		queue_redraw()

@export_group("Environment Images")
@export var island_base_texture: Texture2D
@export var show_subtle_grid_lines: bool = false

@export_group("Sanctuary Obstacles")
@export var min_starting_obstacles: int = 5
@export var max_starting_obstacles: int = 10

@export_group("Visuals & Colors")
@export var grass_color: Color = Color(0.18, 0.35, 0.16, 0.08)
@export var grass_alt_color: Color = Color(0.17, 0.33, 0.15, 0.08)
@export var grass_border_color: Color = Color(0.10, 0.23, 0.10, 0.055)
@export var hover_outline_color: Color = Color.WHITE
@export var hover_outline_width: float = 2.0
@export var hover_fill_color: Color = Color(1.0, 1.0, 1.0, 0.18)

@export_group("Camera Settings")
@export var zoom_speed: float = 0.1
@export var min_zoom: float = 0.5
@export var max_zoom: float = 3.0
@export var camera_bounds_margin: float = 220.0

var island_base_image: Sprite2D
var pvp_scout_container: Node2D
var _black_key_material: ShaderMaterial

var hovered_tile: Vector2i = Vector2i(-9999, -9999)
var has_hover: bool = false
var _footprint_origin: Vector2i = Vector2i.ZERO
var _footprint_size: Vector2i = Vector2i.ZERO
var _footprint_valid: bool = true
var _show_footprint: bool = false

var camera: Camera2D
var background_layer: WorldBackground
var is_dragging: bool = false
var _touch_points: Dictionary = {}      # finger index -> last screen position
var _touch_moved: float = 0.0
var _touch_pinch_distance: float = 0.0
var style_score: int = 0

func _ready() -> void:
	_cleanup_legacy_border_containers()
	_setup_environment_materials_and_nodes()
	_update_island_base_sprite()
	_setup_camera()
	_setup_background()
	_connect_style_score_signals()
	call_deferred("_initialize_sanctuary_entities")
	queue_redraw()
	call_deferred("_consume_menu_handoff")

## The main menu can ask the hub to raise one of its overlay panels on arrival
## (ROSTER in the menu's nav strip). The request is a static on the menu script
## because the menu scene is freed before this one exists; it is cleared here so
## a later plain "go to base" does not reopen the panel.
func _consume_menu_handoff() -> void:
	var menu_script: Script = load("res://Scenes/UI/MainMenu.gd") as Script
	if menu_script == null:
		return
	var requested: String = str(menu_script.get("pending_panel"))
	if requested.is_empty():
		return
	menu_script.set("pending_panel", "")
	# One more frame so the UI manager has finished building its overlay host.
	await get_tree().process_frame
	var ui: Node = get_node_or_null("CanvasLayer")
	if ui == null:
		return
	if requested == "roster" and ui.has_method("open_roster_panel"):
		ui.call("open_roster_panel")
	elif requested == "shop" and ui.has_method("open_shop_panel"):
		ui.call("open_shop_panel")

func _cleanup_legacy_border_containers() -> void:
	# Cleanly strip any legacy MountainContainer or WaterfallContainer nodes if present
	for legacy_name in ["MountainContainer", "WaterfallContainer"]:
		var legacy_node: Node = get_node_or_null(legacy_name)
		if legacy_node:
			legacy_node.queue_free()

func _setup_environment_materials_and_nodes() -> void:
	# Environment art is alpha-baked offline (Scripts/tools/bake_mutant_sheets.py),
	# so no chroma-key material is needed here. The shader is still attached as a
	# fallback for any texture that has not been baked yet.
	var key_shader: Shader = null
	if ResourceLoader.exists(BLACK_KEY_SHADER_PATH):
		key_shader = load(BLACK_KEY_SHADER_PATH) as Shader

	# Prefer the authored lush island over the scene inspector texture.
	if ResourceLoader.exists(FLOATING_ISLAND_TEX_PATH):
		island_base_texture = load(FLOATING_ISLAND_TEX_PATH) as Texture2D
	elif not island_base_texture and ResourceLoader.exists(FLOATING_ISLAND_FALLBACK_PATH):
		island_base_texture = load(FLOATING_ISLAND_FALLBACK_PATH) as Texture2D

	island_base_image = get_node_or_null("IslandBaseImage") as Sprite2D
	if not island_base_image:
		island_base_image = Sprite2D.new()
		island_base_image.name = "IslandBaseImage"
		add_child(island_base_image)
		move_child(island_base_image, 0)

	# Render IslandBaseImage strictly behind the isometric Clash of Clans buildable grid & buildings
	island_base_image.z_index = -50
	island_base_image.z_as_relative = false
	if key_shader and island_texture_needs_key():
		_black_key_material = ShaderMaterial.new()
		_black_key_material.shader = key_shader
		island_base_image.material = _black_key_material

## True only for art that still carries the magenta background key.
func island_texture_needs_key() -> bool:
	var tex: Texture2D = island_base_texture
	if tex == null and ResourceLoader.exists(FLOATING_ISLAND_TEX_PATH):
		tex = load(FLOATING_ISLAND_TEX_PATH) as Texture2D
	if tex == null:
		return false
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return false
	var probe: Color = img.get_pixel(2, 2)
	return probe.a > 0.5 and probe.r > 0.8 and probe.b > 0.8 and probe.g < 0.25

func _update_island_base_sprite() -> void:
	if not island_base_image:
		return
	if island_base_texture:
		island_base_image.texture = island_base_texture

	if not island_base_image.texture:
		return

	# Fit the cell OUTER vertices, not the grid cell centres, to the grass diamond.
	# Independent X/Y fitting also honours inspector tile-aspect overrides.
	var half_grid := Vector2(tile_width, tile_height) * (float(map_radius) + 0.5)
	var fit: Vector2 = half_grid / GRASS_HALF_SIZE
	island_base_image.scale = fit
	var texture_center: Vector2 = island_base_image.texture.get_size() * 0.5
	island_base_image.position = (texture_center - GRASS_CENTER) * fit
	_update_cosmetic_border()

func _update_cosmetic_border() -> void:
	if not is_inside_tree():
		return
	var decor: EdgeDecor = get_node_or_null("CosmeticIslandEdge") as EdgeDecor
	if not decor:
		decor = EdgeDecor.new()
		decor.name = "CosmeticIslandEdge"
		decor.z_index = -1
		decor.z_as_relative = false
		add_child(decor)
	decor.rebuild(map_radius, Vector2(tile_width, tile_height))
	_update_cliff_accents()


func _update_cliff_accents() -> void:
	# Cosmetic-only sprites: no collision, input, BuildingManager, or save data.
	var container: Node2D = get_node_or_null("CosmeticCliffAccents") as Node2D
	if not container:
		container = Node2D.new()
		container.name = "CosmeticCliffAccents"
		container.z_index = -2
		container.z_as_relative = false
		add_child(container)
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
	var waterfall_path := "res://Assets/Environment/Decorations/Env_Waterfall_Base.png"
	var steps_path := "res://Assets/Environment/Decorations/Env_Stone_Steps.png"
	var dirt_path := "res://Assets/Environment/Decorations/Env_Dirt_Path.png"
	var crystal_path := "res://Assets/Environment/Decorations/Env_Crystal_Cluster.png"
	var edge: int = map_radius + 1
	# Coordinates are outside the buildable grid; sprites never register obstacles.
	var waterfalls: Array[Vector2i] = [Vector2i(-edge, edge), Vector2i(edge, -edge), Vector2i(edge, edge)]
	for cell in waterfalls:
		_add_cliff_sprite(container, waterfall_path, cell, tile_height * 4.0, 0.08)
	var details: Array[Dictionary] = [
		{"path": dirt_path, "cell": Vector2i(edge, 2), "height": 1.8, "anchor": 0.5},
		{"path": steps_path, "cell": Vector2i(edge, 1), "height": 2.0, "anchor": 0.65},
		{"path": steps_path, "cell": Vector2i(edge, 3), "height": 1.7, "anchor": 0.65},
		{"path": crystal_path, "cell": Vector2i(-edge, 4), "height": 1.8, "anchor": 1.0},
		{"path": crystal_path, "cell": Vector2i(4, edge), "height": 1.8, "anchor": 1.0},
	]
	for detail in details:
		var detail_cell: Vector2i = detail["cell"]
		_add_cliff_sprite(container, str(detail["path"]), detail_cell, tile_height * float(detail["height"]), float(detail["anchor"]))


func _add_cliff_sprite(container: Node2D, path: String, cell: Vector2i, height: float, anchor_y: float) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path) as Texture2D
	if tex == null or tex.get_height() <= 0:
		return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.z_index = 0
	sprite.centered = false
	sprite.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height() * anchor_y)
	sprite.scale = Vector2.ONE * height / float(tex.get_height())
	sprite.position = map_to_world(cell)
	container.add_child(sprite)
	if path.ends_with("Env_Waterfall_Base.png"):
		_add_waterfall_particles(sprite, tex.get_size())


func _add_waterfall_particles(waterfall: Sprite2D, texture_size: Vector2) -> void:
	# Particle positions live in sprite coordinates, following its scale and root.
	var drop: Texture2D = load("res://Assets/Environment/Particles/Water_Droplet.png") as Texture2D
	if drop == null:
		return
	var top: float = waterfall.offset.y + texture_size.y * 0.12
	var bottom: float = waterfall.offset.y + texture_size.y * 0.88
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(0.7, 1.0, 1.0, 0.0), Color(0.75, 1.0, 1.0, 0.75), Color(0.6, 0.92, 1.0, 0.65), Color(0.6, 0.92, 1.0, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	var stream_material := ParticleProcessMaterial.new()
	stream_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	stream_material.emission_box_extents = Vector3(texture_size.x * 0.13, 2.0, 0.0)
	stream_material.particle_flag_disable_z = true
	stream_material.gravity = Vector3(0, 980, 0)
	stream_material.direction = Vector3(0, 1, 0)
	stream_material.spread = 3.0
	stream_material.initial_velocity_min = 0.0
	stream_material.initial_velocity_max = 15.0
	stream_material.scale_min = 0.4
	stream_material.scale_max = 0.8
	stream_material.color_ramp = ramp
	var stream := GPUParticles2D.new()
	stream.name = "WaterFlow"
	stream.position = Vector2(0, top)
	stream.texture = drop
	stream.process_material = stream_material
	stream.amount = 38
	stream.lifetime = sqrt(2.0 * (bottom - top) / 980.0)
	stream.preprocess = stream.lifetime
	stream.local_coords = true
	stream.visibility_rect = Rect2(-texture_size.x, -100, texture_size.x * 2.0, texture_size.y + 200)
	stream.emitting = true
	waterfall.add_child(stream)
	var splash_material := ParticleProcessMaterial.new()
	splash_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	splash_material.emission_box_extents = Vector3(texture_size.x * 0.12, 2.0, 0.0)
	splash_material.particle_flag_disable_z = true
	splash_material.gravity = Vector3(0, 980, 0)
	splash_material.direction = Vector3(0, -1, 0)
	splash_material.spread = 65.0
	splash_material.initial_velocity_min = 90.0
	splash_material.initial_velocity_max = 180.0
	splash_material.scale_min = 0.2
	splash_material.scale_max = 0.4
	splash_material.color_ramp = ramp
	var splash := GPUParticles2D.new()
	splash.name = "WaterSplash"
	splash.position = Vector2(0, bottom)
	splash.texture = drop
	splash.process_material = splash_material
	splash.amount = 12
	splash.lifetime = 0.4
	splash.preprocess = splash.lifetime
	splash.local_coords = true
	splash.visibility_rect = Rect2(-texture_size.x, -150, texture_size.x * 2.0, 300)
	splash.emitting = true
	waterfall.add_child(splash)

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
			if abs(x) <= 3 and abs(y) <= 3:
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
		obs.obstacle_type = rng.randi_range(0, 3) as Obstacle.ObstacleType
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

# --- PHASE 4: CENTRALIZED MODAL INPUT GUARD (Prevents clicks/scrolls leaking to map underneath UI) ---

func is_ui_modal_open() -> bool:
	if get_node_or_null("PauseMenu"):
		return true

	# Check ShopUI (full-screen takeover, so its own is_open() is authoritative)
	var shop_ui: Node = get_node_or_null("ShopUI")
	if shop_ui and shop_ui.has_method("is_open") and bool(shop_ui.call("is_open")):
		return true

	# Check WorldMap sibling CanvasLayer modals (RosterUI, DNASplicerUI, AchievementsUI, DailyLoginUI, LeaderboardUI)
	for modal_name in ["RosterUI", "DNASplicerUI", "AchievementsUI", "DailyLoginUI", "LeaderboardUI", "SettingsMenu"]:
		var layer_node: Node = get_node_or_null(modal_name)
		if layer_node:
			if layer_node is CanvasItem and (layer_node as CanvasItem).visible:
				return true
			if layer_node is CanvasLayer:
				if not (layer_node as CanvasLayer).visible:
					continue
				for ch in layer_node.get_children():
					if ch is Control and (ch as Control).visible:
						return true

	# Check HUD CanvasLayer popups (SettingsMenu, MailboxPopup, AttackModeModal, ConfirmationDialog)
	var hud: Node = get_node_or_null("CanvasLayer")
	if hud:
		for popup_name in ["MailboxPopup", "AttackModeModal", "SettingsMenu", "ConfirmationDialog"]:
			var pop: Node = hud.get_node_or_null(popup_name)
			if pop:
				if pop is Control and (pop as Control).visible:
					return true
				elif pop is CanvasLayer and (pop as CanvasLayer).visible:
					return true

	return false

# --- CO-ORDINATED CLASH-OF-CLANS FOOTPRINT OVERLAY ---

func set_placement_footprint_preview(origin: Vector2i, size: Vector2i, valid: bool) -> void:
	_footprint_origin = origin
	_footprint_size = size
	_footprint_valid = valid
	_show_footprint = true
	queue_redraw()

func clear_placement_footprint_preview() -> void:
	if _show_footprint:
		_show_footprint = false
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
	var outer_radius: int = map_radius + 2
	var half_x: float = float(outer_radius + 1) * tile_width + camera_bounds_margin
	var top_y: float = -float(outer_radius + 1) * tile_height - 90.0 - camera_bounds_margin
	var bottom_y: float = float(outer_radius + 1) * tile_height + 240.0 + camera_bounds_margin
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
	if get_node_or_null("PauseMenu") or not ResourceLoader.exists(PAUSE_MENU_SCENE_PATH):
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
	# The camera is built in _setup_camera(); if a stray event arrives before that
	# (or the node was freed) every branch below would dereference null.
	if camera == null or not is_instance_valid(camera):
		return
	if is_ui_modal_open():
		if is_dragging:
			is_dragging = false
			_notify_hud_panning(false)
		return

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
	elif event is InputEventMagnifyGesture:
		# Trackpads on desktop and pinch-zoom on Android both arrive as magnify.
		var target_zoom: float = camera.zoom.x * event.factor
		target_zoom = clampf(target_zoom, min_zoom, max_zoom)
		camera.zoom = Vector2(target_zoom, target_zoom)
		_clamp_camera_position()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_points[event.index] = event.position
			_touch_moved = 0.0
		else:
			_touch_points.erase(event.index)
		if _touch_points.is_empty():
			_touch_moved = 0.0
			if is_dragging:
				is_dragging = false
				_notify_hud_panning(false)
		_touch_pinch_distance = _current_pinch_distance()
	elif event is InputEventScreenDrag:
		_touch_points[event.index] = event.position
		if _touch_points.size() >= 2:
			if is_dragging:
				is_dragging = false
				_notify_hud_panning(false)
			var dist: float = _current_pinch_distance()
			if _touch_pinch_distance > 1.0 and dist > 1.0:
				var z: float = clampf(camera.zoom.x * (dist / _touch_pinch_distance), min_zoom, max_zoom)
				camera.zoom = Vector2(z, z)
				_clamp_camera_position()
			_touch_pinch_distance = dist
			_touch_moved += event.relative.length()
		else:
			# One-finger drag pans the map (right-drag equivalent on desktop).
			if not is_dragging:
				is_dragging = true
				_notify_hud_panning(true)
			camera.position -= event.relative / camera.zoom
			_clamp_camera_position()
			_touch_moved += event.relative.length()

## Pinch distance between the two tracked touch points (0.0 when fewer than two).
func _current_pinch_distance() -> float:
	var pts: Array = []
	for key in _touch_points.keys():
		var p: Vector2 = _touch_points[key]
		if p != Vector2.INF:
			pts.append(p)
	if pts.size() < 2:
		return 0.0
	return (pts[0] as Vector2).distance_to(pts[1] as Vector2)



# --- MAP LOGIC ---
func _input(event: InputEvent) -> void:
	if is_ui_modal_open():
		if has_hover:
			has_hover = false
			queue_redraw()
		return

	# Touch screens never emit InputEventMouseMotion on Android, so follow a
	# dragging finger for the hover highlight too (desktop keeps the pointer path).
	var hover_screen: Vector2 = Vector2.INF
	if event is InputEventMouseMotion or event is InputEventScreenTouch:
		hover_screen = event.position
	elif event is InputEventScreenDrag:
		hover_screen = event.position

	if hover_screen == Vector2.INF:
		return

	if true:
		var mouse_local: Vector2 = get_canvas_transform().affine_inverse() * hover_screen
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

# --- SIMULATED PVP BASE SCOUTING MODE ---
func enter_pvp_scout_mode(rival_name: String, rival_buildings: Array[Dictionary]) -> void:
	exit_pvp_scout_mode(false)

	var bm: BuildingManager = get_node_or_null("BuildingManager") as BuildingManager
	if bm:
		bm.visible = false
	if island_base_image:
		island_base_image.modulate = Color(1.0, 0.88, 0.90, 1.0)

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
	if restore_tint and island_base_image:
		island_base_image.modulate = Color.WHITE

func _draw() -> void:
	if show_subtle_grid_lines:
		for d in range(-2 * map_radius, 2 * map_radius + 1):
			for x in range(-map_radius, map_radius + 1):
				var y: int = d - x
				if abs(y) > map_radius:
					continue
				_draw_grass_tile(Vector2i(x, y))

		# Quiet perimeter beneath the cosmetic forest/rock ring.
		var top_pt: Vector2 = map_to_world(Vector2i(-map_radius, -map_radius)) + Vector2(0.0, -tile_height * 0.5)
		var right_pt: Vector2 = map_to_world(Vector2i(map_radius, -map_radius)) + Vector2(tile_width * 0.5, 0.0)
		var bottom_pt: Vector2 = map_to_world(Vector2i(map_radius, map_radius)) + Vector2(0.0, tile_height * 0.5)
		var left_pt: Vector2 = map_to_world(Vector2i(-map_radius, map_radius)) + Vector2(-tile_width * 0.5, 0.0)
		draw_polyline(
			PackedVector2Array([top_pt, right_pt, bottom_pt, left_pt, top_pt]),
			Color(0.35, 0.52, 0.28, 0.05),
			2.0,
			true
		)

	if _show_footprint and _footprint_size.x > 0 and _footprint_size.y > 0:
		_draw_footprint_overlay()
	elif has_hover:
		_draw_hover_overlay(hovered_tile)

func _draw_footprint_overlay() -> void:
	var fill_col: Color = Color(0.18, 0.92, 0.42, 0.34) if _footprint_valid else Color(0.96, 0.24, 0.24, 0.38)
	var line_col: Color = Color(0.35, 1.0, 0.58, 0.95) if _footprint_valid else Color(1.0, 0.38, 0.38, 0.95)

	for dx in range(_footprint_size.x):
		for dy in range(_footprint_size.y):
			var cell := Vector2i(_footprint_origin.x + dx, _footprint_origin.y + dy)
			var center: Vector2 = map_to_world(cell)
			var pts: PackedVector2Array = _get_diamond_points(center)
			draw_colored_polygon(pts, fill_col)
			var outline_pts: PackedVector2Array = pts.duplicate()
			outline_pts.append(pts[0])
			draw_polyline(outline_pts, line_col, 2.0, true)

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
