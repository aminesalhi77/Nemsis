extends Node2D
class_name BuildingManager

@export var world_map: WorldMap
@export var valid_ghost_color: Color = Color(0.4, 1.0, 0.4, 0.65)
@export var invalid_ghost_color: Color = Color(1.0, 0.25, 0.25, 0.65)

var buildings_container: Node2D
var placed_buildings: Dictionary = {} # Maps Vector2i -> Building
var ghost_building: Building = null
var moving_building: Building = null
var moving_original_coord: Vector2i = Vector2i(-9999, -9999)
var current_snapped_cell: Vector2i = Vector2i(-9999, -9999)
var is_current_placement_valid: bool = false

func _ready() -> void:
	if not world_map: world_map = get_parent() as WorldMap
	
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

func start_placement(scene: PackedScene) -> void:
	_cancel_active_ghost()
	if not scene: return
		
	var instance = scene.instantiate()
	if instance is Building:
		ghost_building = instance
	else:
		instance.queue_free()
		return
		
	add_child(ghost_building)
	_update_ghost_position()

func pick_up_building(building: Building) -> void:
	_cancel_active_ghost()
	moving_building = building
	moving_original_coord = building.grid_position
	
	# Remove all occupied tiles from the dictionary
	for x in range(building.grid_size.x):
		for y in range(building.grid_size.y):
			var cell = building.grid_position + Vector2i(x, y)
			placed_buildings.erase(cell)
			
	ghost_building = moving_building
	ghost_building.reparent(self)
	_update_ghost_position()

func _update_ghost_position() -> void:
	if not ghost_building: return
		
	var mouse_world: Vector2 = get_global_mouse_position()
	var mouse_cell: Vector2i = world_to_map(mouse_world)
	
	# Calculate the offset so the building centers on the mouse
	var half_size = Vector2i(int((ghost_building.grid_size.x - 1) / 2.0), int((ghost_building.grid_size.y - 1) / 2.0))
	current_snapped_cell = mouse_cell - half_size
	
	var center_offset = Vector2((ghost_building.grid_size.x - 1) * 0.5, (ghost_building.grid_size.y - 1) * 0.5)
	var snapped_world_pos: Vector2 = map_to_world(current_snapped_cell + Vector2i(center_offset))
	
	ghost_building.position = snapped_world_pos
	is_current_placement_valid = _check_tile_validity(current_snapped_cell, ghost_building.grid_size)
	ghost_building.modulate = valid_ghost_color if is_current_placement_valid else invalid_ghost_color
	ghost_building.z_index = 200

func _handle_left_click() -> void:
	if ghost_building:
		# Force an update right before checking validity so the first click always works!
		_update_ghost_position() 
		
		if is_current_placement_valid:
			_commit_placement()
		return
		
	var clicked_cell: Vector2i = world_to_map(get_global_mouse_position())
	if placed_buildings.has(clicked_cell):
		var building = placed_buildings[clicked_cell]
		pick_up_building(building)

func _commit_placement() -> void:
	var target_cell: Vector2i = current_snapped_cell
	var center_offset = Vector2((ghost_building.grid_size.x - 1) * 0.5, (ghost_building.grid_size.y - 1) * 0.5)
	var target_world: Vector2 = map_to_world(target_cell + Vector2i(center_offset))
	
	ghost_building.reparent(buildings_container)
	ghost_building.set_grid_position(target_cell, target_world)
	ghost_building.set_ghost_mode(false)
	
	# Register all occupied tiles
	for x in range(ghost_building.grid_size.x):
		for y in range(ghost_building.grid_size.y):
			var cell = target_cell + Vector2i(x, y)
			placed_buildings[cell] = ghost_building
			
	ghost_building = null
	moving_building = null

func _handle_right_click_cancel() -> void:
	if not ghost_building: return
	if moving_building:
		ghost_building.reparent(buildings_container)
		
		# Recalculate the visual center when returning to the original position
		var center_offset = Vector2((ghost_building.grid_size.x - 1) * 0.5, (ghost_building.grid_size.y - 1) * 0.5)
		var target_world = map_to_world(moving_original_coord + Vector2i(center_offset))
		
		ghost_building.set_grid_position(moving_original_coord, target_world)
		ghost_building.set_ghost_mode(false)
		
		for x in range(ghost_building.grid_size.x):
			for y in range(ghost_building.grid_size.y):
				placed_buildings[moving_original_coord + Vector2i(x,y)] = moving_building
		ghost_building = null
		moving_building = null
	else:
		_cancel_active_ghost()

func _cancel_active_ghost() -> void:
	if ghost_building and ghost_building != moving_building:
		ghost_building.queue_free()
	ghost_building = null
	moving_building = null

func _check_tile_validity(cell: Vector2i, size: Vector2i) -> bool:
	if not world_map: return false
	
	# Check every tile the building wants to occupy
	for x in range(size.x):
		for y in range(size.y):
			var check_cell = cell + Vector2i(x, y)
			
			# 1. Check map bounds
			if abs(check_cell.x) > world_map.map_radius or abs(check_cell.y) > world_map.map_radius:
				return false
				
			# 2. Check if occupied
			if placed_buildings.has(check_cell):
				return false
				
	return true

func map_to_world(grid: Vector2i) -> Vector2:
	return world_map.map_to_world(grid)

func world_to_map(world_pos: Vector2) -> Vector2i:
	return world_map.world_to_map(world_pos)
