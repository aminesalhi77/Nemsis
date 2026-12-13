extends Building
## One player-placed ground tile. It occupies one actual grid cell, serializes
## as a Building, and gives neither income nor style bonus.
func _initialize_economy_defaults() -> void:
	building_data["income"] = 0
	max_storage = 0
	vault_capacity_bonus = 0
	style_bonus = 0

func _setup_ground_shadow() -> void:
	pass

func _apply_footprint_scale() -> void:
	if not sprite or not sprite.texture:
		return
	var manager: Variant = _building_manager()
	var tile := Vector2(64.0, 32.0)
	if manager and manager.world_map:
		tile = Vector2(manager.world_map.tile_width, manager.world_map.tile_height)
	var texture_size: Vector2 = sprite.texture.get_size()
	sprite.scale = Vector2(tile.x / texture_size.x, tile.y / texture_size.y)

func _recalculate_sprite_offset() -> void:
	if sprite and sprite.texture:
		sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.5)

func set_ghost_mode(active: bool, valid: bool = true) -> void:
	super.set_ghost_mode(active, valid)
	if not active:
		z_index = -10
