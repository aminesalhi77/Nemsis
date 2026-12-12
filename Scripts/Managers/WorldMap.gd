extends Node2D
class_name WorldMap

const GROUND_TEX_PATH: String = "res://Assets/Environment/GroundedMap_BG.png"
# Calibrated against the 2x-upscaled artwork: the clear grass diamond is centred
# here; its conservative half-extents exclude the painted perimeter ruins.
const GROUND_SOURCE_SIZE := Vector2(2730.0, 1536.0)
const GROUND_FIELD_CENTER := Vector2(1364.0, 750.0)
const GROUND_FIELD_HALF := Vector2(1020.0, 610.0)
const PORTAL_TEXTURE: Texture2D = preload("res://Assets/Environment/Portal_Vortex.png")
const PORTAL_SHADER: Shader = preload("res://Scripts/Shaders/GroundedPortal.gdshader")
const RUNE_TEXTURE: Texture2D = preload("res://Assets/Environment/Ground_Rune.png")
const RUNE_SHADER: Shader = preload("res://Scripts/Shaders/GroundedRune.gdshader")

const PAUSE_MENU_SCENE_PATH: String = "res://Scenes/UI/PauseMenu.tscn"

@export_group("Grid Settings")
@export var map_radius: int = 20:
	set(value):
		map_radius = maxi(1, value)
		_update_ground()
		_update_camera_limits()
		_on_map_viewport_resized()
		queue_redraw()

@export var tile_width: float = 64.0:
	set(value):
		tile_width = maxf(8.0, value)
		_update_ground()
		_update_camera_limits()
		_on_map_viewport_resized()
		queue_redraw()

@export var tile_height: float = 64.0 * 380.0 / 552.0:
	set(value):
		tile_height = maxf(4.0, value)
		_update_ground()
		_update_camera_limits()
		_on_map_viewport_resized()
		queue_redraw()

@export_group("Environment Images")
@export var ground_texture: Texture2D
@export var show_subtle_grid_lines: bool = false

@export_group("Visuals & Colors")
@export var grass_color: Color = Color(0.18, 0.35, 0.16, 0.08)
@export var grass_alt_color: Color = Color(0.17, 0.33, 0.15, 0.08)
@export var grass_border_color: Color = Color(0.10, 0.23, 0.10, 0.055)
@export var hover_outline_color: Color = Color.WHITE
@export var hover_outline_width: float = 2.0
@export var hover_fill_color: Color = Color(1.0, 1.0, 1.0, 0.18)

@export_group("Camera Settings")
@export var zoom_speed: float = 0.1
@export var min_zoom: float = 0.2
@export var max_zoom: float = 3.0

# Reserved for the future island-map integration. It remains null on the
# playable world until mapping, artwork and save transition are ready.
var _island_placement_adapter: Variant = null

var ground_image: Sprite2D
var pvp_scout_container: Node2D

var hovered_tile: Vector2i = Vector2i(-9999, -9999)
var has_hover: bool = false
var _footprint_origin: Vector2i = Vector2i.ZERO
var _footprint_size: Vector2i = Vector2i.ZERO
var _footprint_valid: bool = true
var _show_footprint: bool = false

var camera: Camera2D
var is_dragging: bool = false
var _touch_points: Dictionary = {}      # finger index -> last screen position
var _touch_moved: float = 0.0
var _touch_pinch_distance: float = 0.0
var style_score: int = 0

func _ready() -> void:
	_setup_ground()
	_update_ground()
	_setup_camera()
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

func _setup_ground() -> void:
	ground_image = get_node_or_null("GroundedMap") as Sprite2D
	if not ground_image:
		ground_image = Sprite2D.new()
		ground_image.name = "GroundedMap"
		add_child(ground_image)
	ground_image.z_index = -50
	ground_image.z_as_relative = false
	if ground_texture == null:
		ground_texture = load(GROUND_TEX_PATH) as Texture2D
	ground_image.texture = ground_texture
	_add_ground_portal()
	_add_ground_rune()


func _add_ground_portal() -> void:
	# Coordinates were measured on the artwork before its 2x upscale.
	# This child follows the background exactly as it scales and the camera pans.
	var portal := Sprite2D.new()
	portal.name = "AnimatedGroundPortal"
	portal.texture = PORTAL_TEXTURE
	portal.position = Vector2(1042.0, 105.5) * 2.0 - GROUND_SOURCE_SIZE * 0.5
	portal.z_index = 1
	var material := ShaderMaterial.new()
	material.shader = PORTAL_SHADER
	portal.material = material
	ground_image.add_child(portal)


func _add_ground_rune() -> void:
	# Relight the existing platform glyph only; no new obstacle or input region.
	var rune := Sprite2D.new()
	rune.name = "AnimatedGroundRune"
	rune.texture = RUNE_TEXTURE
	rune.position = Vector2(301.5, 147.5) * 2.0 - GROUND_SOURCE_SIZE * 0.5
	rune.z_index = 1
	var material := ShaderMaterial.new()
	material.shader = RUNE_SHADER
	rune.material = material
	ground_image.add_child(rune)

func _update_ground() -> void:
	if not is_inside_tree() or not ground_image or not ground_image.texture:
		return
	# A uniform scale preserves the authored composition. The field calibration
	# maps all grid vertices into the short grass, not the decorative perimeter.
	var bounds: Rect2 = get_map_world_bounds()
	ground_image.position = bounds.get_center()
	ground_image.scale = Vector2.ONE * (bounds.size.x / ground_image.texture.get_width())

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
			# Preserve old obstacle data in saves, but do not restore blocking props.
			bm.restore_saved_world(GameManager.saved_buildings_snapshot, [])
	else:
		# New maps start clear; old obstacles remain archived, never spawned.
		GameManager.sync_placed_buildings_snapshot()
	recalculate_style_score()

# BuildingManager retains old obstacle records while this map suppresses them.
func archives_legacy_obstacles() -> bool:
	return true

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
	camera.make_current()
	_update_camera_limits()
	var initial_zoom: float = _effective_min_zoom()
	camera.zoom = Vector2(initial_zoom, initial_zoom)
	if not get_viewport().size_changed.is_connected(_on_map_viewport_resized):
		get_viewport().size_changed.connect(_on_map_viewport_resized)
	_clamp_camera_position()

func get_map_world_bounds() -> Rect2:
	var grid_half: Vector2 = Vector2(tile_width, tile_height) * (float(map_radius) + 0.5)
	var art_scale: float = maxf(grid_half.x / GROUND_FIELD_HALF.x, grid_half.y / GROUND_FIELD_HALF.y)
	var art_size: Vector2 = GROUND_SOURCE_SIZE * art_scale
	var art_origin: Vector2 = -GROUND_FIELD_CENTER * art_scale
	return Rect2(art_origin, art_size)


func _effective_min_zoom() -> float:
	# Never zoom out far enough to show an empty strip outside the terrain.
	var view: Vector2 = get_viewport().get_visible_rect().size
	var bounds: Rect2 = get_map_world_bounds()
	return minf(max_zoom, maxf(min_zoom, maxf(view.x / bounds.size.x, view.y / bounds.size.y)))


func _on_map_viewport_resized() -> void:
	if not camera:
		return
	var z: float = clampf(camera.zoom.x, _effective_min_zoom(), max_zoom)
	camera.zoom = Vector2(z, z)
	_clamp_camera_position()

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
			camera.zoom = camera.zoom.clamp(Vector2(_effective_min_zoom(), _effective_min_zoom()), Vector2(max_zoom, max_zoom))
			_clamp_camera_position()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom -= Vector2(zoom_speed, zoom_speed)
			camera.zoom = camera.zoom.clamp(Vector2(_effective_min_zoom(), _effective_min_zoom()), Vector2(max_zoom, max_zoom))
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
		target_zoom = clampf(target_zoom, _effective_min_zoom(), max_zoom)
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
				var z: float = clampf(camera.zoom.x * (dist / _touch_pinch_distance), _effective_min_zoom(), max_zoom)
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

## Shared placement boundary for new placements, moves and expansion. The
## grounded map retains its original rectangular grid when no adapter exists.
func is_footprint_on_map(origin: Vector2i, size: Vector2i) -> bool:
	if size.x <= 0 or size.y <= 0:
		return false
	if _island_placement_adapter:
		return _island_placement_adapter.footprint_fits(origin, size)
	var last := origin + size - Vector2i.ONE
	return origin.x >= -map_radius and origin.y >= -map_radius and last.x <= map_radius and last.y <= map_radius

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
	if ground_image:
		ground_image.modulate = Color(1.0, 0.88, 0.90, 1.0)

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
	if restore_tint and ground_image:
		ground_image.modulate = Color.WHITE

func _draw() -> void:
	# The grid and footprint are only visible while placing or moving a building.
	# Normal mode remains clean, including when the pointer crosses the map.
	if _show_footprint and _footprint_size.x > 0 and _footprint_size.y > 0:
		_draw_placement_grid()
		_draw_footprint_overlay()

func _draw_placement_grid() -> void:
	# Draw grid-line families, rather than one polygon per tile. This keeps
	# redraws inexpensive as the building ghost moves across the map.
	var top_offset := Vector2(0.0, -tile_height * 0.5)
	var left_offset := Vector2(-tile_width * 0.5, 0.0)
	var right_offset := Vector2(tile_width * 0.5, 0.0)
	var line_color := Color(0.77, 0.91, 1.0, 0.30)
	for k in range(-map_radius, map_radius + 2):
		draw_line(map_to_world(Vector2i(k, -map_radius)) + top_offset,
			map_to_world(Vector2i(k, map_radius)) + left_offset, line_color, 1.0, true)
		draw_line(map_to_world(Vector2i(-map_radius, k)) + top_offset,
			map_to_world(Vector2i(map_radius, k)) + right_offset, line_color, 1.0, true)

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
