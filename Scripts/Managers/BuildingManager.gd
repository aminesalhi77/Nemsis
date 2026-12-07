extends Node2D
class_name BuildingManager

signal grid_entities_changed()

@export var world_map: WorldMap
@export var valid_ghost_color: Color = Color(0.4, 1.0, 0.4, 0.65)
@export var invalid_ghost_color: Color = Color(1.0, 0.25, 0.25, 0.65)

var buildings_container: Node2D
var placed_buildings: Dictionary = {} # Maps Vector2i -> Node2D (Building or Obstacle)
var ghost_building: Building = null
var moving_building: Building = null
var moving_original_coord: Vector2i = Vector2i(-9999, -9999)
var current_snapped_cell: Vector2i = Vector2i(-9999, -9999)
var is_current_placement_valid: bool = false

func _ready() -> void:
	if not world_map:
		world_map = get_parent() as WorldMap

	buildings_container = Node2D.new()
	buildings_container.name = "PlacedBuildings"
	buildings_container.y_sort_enabled = true
	add_child(buildings_container)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_ghost_position()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_handle_left_click()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_handle_right_click_cancel()

func register_obstacle(obstacle: Obstacle, cell: Vector2i) -> bool:
	if not obstacle or placed_buildings.has(cell):
		return false

	if obstacle.get_parent() != buildings_container:
		if obstacle.get_parent():
			obstacle.reparent(buildings_container)
		else:
			buildings_container.add_child(obstacle)

	var world_pos: Vector2 = map_to_world(cell)
	obstacle.setup(obstacle.obstacle_type, cell, world_pos)
	placed_buildings[cell] = obstacle

	if not obstacle.cleared.is_connected(_on_obstacle_cleared):
		obstacle.cleared.connect(_on_obstacle_cleared)

	grid_entities_changed.emit()
	return true

func _on_obstacle_cleared(obstacle: Obstacle, cell: Vector2i) -> void:
	if placed_buildings.get(cell, null) == obstacle:
		placed_buildings.erase(cell)
	grid_entities_changed.emit()

func start_placement(scene: PackedScene) -> void:
	_cancel_active_ghost()
	if not scene:
		return

	var instance: Node = scene.instantiate()
	if instance is Building:
		ghost_building = instance as Building
		ghost_building.set_ghost_mode(true, true)
	else:
		instance.queue_free()
		return

	add_child(ghost_building)
	_update_ghost_position()

func pick_up_building(building: Building) -> void:
	if not building:
		return
	_cancel_active_ghost()
	moving_building = building
	moving_original_coord = building.grid_position

	for x in range(building.grid_size.x):
		for y in range(building.grid_size.y):
			var cell: Vector2i = building.grid_position + Vector2i(x, y)
			placed_buildings.erase(cell)

	ghost_building = moving_building
	ghost_building.set_ghost_mode(true, true)
	ghost_building.reparent(self)
	_update_ghost_position()

func _update_ghost_position() -> void:
	if not ghost_building or not world_map:
		return

	var mouse_world: Vector2 = get_global_mouse_position()
	var mouse_cell: Vector2i = world_to_map(mouse_world)

	var half_size := Vector2i(int((ghost_building.grid_size.x - 1) / 2.0), int((ghost_building.grid_size.y - 1) / 2.0))
	current_snapped_cell = mouse_cell - half_size

	var center_offset := Vector2((ghost_building.grid_size.x - 1) * 0.5, (ghost_building.grid_size.y - 1) * 0.5)
	var snapped_world_pos: Vector2 = map_to_world_fractional(Vector2(current_snapped_cell) + center_offset)

	ghost_building.position = snapped_world_pos
	is_current_placement_valid = _check_tile_validity(current_snapped_cell, ghost_building.grid_size)
	ghost_building.modulate = valid_ghost_color if is_current_placement_valid else invalid_ghost_color
	ghost_building.z_index = 200

func _handle_left_click() -> void:
	if ghost_building:
		_update_ghost_position()
		if is_current_placement_valid:
			_commit_placement()
		return

	var clicked_cell: Vector2i = world_to_map(get_global_mouse_position())
	if placed_buildings.has(clicked_cell):
		var target_entity: Object = placed_buildings[clicked_cell]
		_open_interaction_for_entity(target_entity)
	else:
		_hide_info_panel()

func _open_interaction_for_entity(entity: Object) -> void:
	if not world_map:
		return

	if entity is Building:
		var b: Building = entity as Building
		if b.is_dna_splicer():
			var splicer_ui: Node = world_map.get_node_or_null("DNASplicerUI")
			if splicer_ui and splicer_ui.has_method("open_splicer"):
				_hide_info_panel()
				splicer_ui.open_splicer(b)
				return

		var panel: BuildingInfoPanel = _get_or_find_info_panel()
		if panel:
			panel.open_panel(b)
	elif entity is Obstacle:
		var obs: Obstacle = entity as Obstacle
		var panel: BuildingInfoPanel = _get_or_find_info_panel()
		if panel:
			panel.open_obstacle_panel(obs)

func _get_or_find_info_panel() -> BuildingInfoPanel:
	if not world_map:
		return null
	var hud: Node = world_map.get_node_or_null("CanvasLayer")
	if hud:
		var p: BuildingInfoPanel = hud.get_node_or_null("BuildingInfoPanel") as BuildingInfoPanel
		if p:
			p.building_manager = self
			return p
	var direct_p: BuildingInfoPanel = world_map.get_node_or_null("BuildingInfoPanel") as BuildingInfoPanel
	if direct_p:
		direct_p.building_manager = self
	return direct_p

func _hide_info_panel() -> void:
	var panel: BuildingInfoPanel = _get_or_find_info_panel()
	if panel:
		panel.close_panel()

func _commit_placement() -> void:
	var target_cell: Vector2i = current_snapped_cell
	var center_offset := Vector2((ghost_building.grid_size.x - 1) * 0.5, (ghost_building.grid_size.y - 1) * 0.5)
	var target_world: Vector2 = map_to_world_fractional(Vector2(target_cell) + center_offset)

	ghost_building.reparent(buildings_container)
	ghost_building.set_grid_position(target_cell, target_world)
	ghost_building.set_ghost_mode(false)

	for x in range(ghost_building.grid_size.x):
		for y in range(ghost_building.grid_size.y):
			var cell: Vector2i = target_cell + Vector2i(x, y)
			placed_buildings[cell] = ghost_building

	ghost_building = null
	moving_building = null
	GameManager.buildings_updated.emit()
	grid_entities_changed.emit()

func _handle_right_click_cancel() -> void:
	if not ghost_building:
		return
	if moving_building:
		ghost_building.reparent(buildings_container)

		var center_offset := Vector2((ghost_building.grid_size.x - 1) * 0.5, (ghost_building.grid_size.y - 1) * 0.5)
		var target_world: Vector2 = map_to_world_fractional(Vector2(moving_original_coord) + center_offset)

		ghost_building.set_grid_position(moving_original_coord, target_world)
		ghost_building.set_ghost_mode(false)

		for x in range(ghost_building.grid_size.x):
			for y in range(ghost_building.grid_size.y):
				placed_buildings[moving_original_coord + Vector2i(x, y)] = moving_building
		ghost_building = null
		moving_building = null
		GameManager.buildings_updated.emit()
		grid_entities_changed.emit()
	else:
		_cancel_active_ghost()

func _cancel_active_ghost() -> void:
	if ghost_building and ghost_building != moving_building:
		ghost_building.queue_free()
	ghost_building = null
	moving_building = null

func _check_tile_validity(cell: Vector2i, size: Vector2i) -> bool:
	if not world_map:
		return false

	for x in range(size.x):
		for y in range(size.y):
			var check_cell: Vector2i = cell + Vector2i(x, y)

			if abs(check_cell.x) > world_map.map_radius or abs(check_cell.y) > world_map.map_radius:
				return false

			if placed_buildings.has(check_cell):
				return false

	return true

func get_unique_placed_buildings() -> Array[Building]:
	var unique_list: Array[Building] = []
	var seen: Dictionary = {}
	for val in placed_buildings.values():
		if val is Building and is_instance_valid(val):
			var b: Building = val as Building
			if not b.is_ghost and not seen.has(b):
				seen[b] = true
				unique_list.append(b)
	return unique_list

func map_to_world(grid: Vector2i) -> Vector2:
	return world_map.map_to_world(grid)

func map_to_world_fractional(grid_f: Vector2) -> Vector2:
	return Vector2(
		(grid_f.x - grid_f.y) * (world_map.tile_width * 0.5),
		(grid_f.x + grid_f.y) * (world_map.tile_height * 0.5)
	)

func world_to_map(world_pos: Vector2) -> Vector2i:
	return world_map.world_to_map(world_pos)
