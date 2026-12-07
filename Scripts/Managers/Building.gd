extends Node2D
class_name Building

@export var building_name: String = "Basic Building"
@export var grid_size: Vector2i = Vector2i(1, 1) # E.g., 4x4 for Town Hall
@export var building_data: Dictionary = {}

@export_group("Upgrade Settings")
@export var current_level: int = 1
@export var max_level: int = 3
@export var upgrade_cost: int = 500
@export var level_textures: Array[Texture2D] = []

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D

var grid_position: Vector2i = Vector2i.ZERO

func _ready() -> void:
	GameManager.register_building(self)
	_apply_level_visuals()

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

func is_max_level() -> bool:
	return current_level >= max_level

func upgrade_building() -> bool:
	if current_level >= max_level:
		return false

	current_level += 1

	# Double the income per level
	var current_income: int = int(building_data.get("income", 0))
	if current_income > 0:
		building_data["income"] = current_income * 2

	_apply_level_visuals()
	return true

func _apply_level_visuals() -> void:
	if not sprite:
		sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		return

	var tex_index: int = current_level - 1
	if tex_index >= 0 and tex_index < level_textures.size() and level_textures[tex_index] != null:
		sprite.texture = level_textures[tex_index]
		_recalculate_sprite_offset()

func _recalculate_sprite_offset() -> void:
	if not sprite or not sprite.texture:
		return

	# Keep the bottom tip of the centered sprite anchored to the building's (0, 0) origin.
	# In Godot 4, Sprite2D.offset is in local texture space (scaled automatically by sprite.scale).
	if sprite.centered:
		sprite.offset.y = -sprite.texture.get_height() * 0.5
	else:
		sprite.offset.y = -sprite.texture.get_height()
