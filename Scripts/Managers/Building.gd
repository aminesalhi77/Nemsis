extends Node2D
class_name Building

@export var building_name: String = "Basic Building"
@export var grid_size: Vector2i = Vector2i(1, 1) # E.g., 4x4 for Town Hall
@export var building_data: Dictionary = {}

var grid_position: Vector2i = Vector2i.ZERO

func _ready() -> void:
	GameManager.register_building(self)

func _exit_tree() -> void:
	GameManager.unregister_building(self)

func set_grid_position(grid_pos: Vector2i, world_pos: Vector2) -> void:
	grid_position = grid_pos
	position = world_pos

func set_ghost_mode(is_ghost: bool, is_valid: bool = true) -> void:
	if is_ghost:
		modulate = Color(0.4, 1.0, 0.4, 0.65) if is_valid else Color(1.0, 0.3, 0.3, 0.65)
		z_index = 100
	else:
		modulate = Color.WHITE
		# Adjust z_index based on the bottom-most tile so it sorts correctly
		z_index = grid_position.x + grid_position.y + grid_size.x + grid_size.y
