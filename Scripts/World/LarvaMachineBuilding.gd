extends Building
## Timed larva chambers; save and target-PC visual verification remain necessary.

func _initialize_economy_defaults() -> void:
	building_data["income"] = 0
	max_storage = 0
	vault_capacity_bonus = 0
	style_bonus = 0

func grows_with_level() -> bool:
	return true

func footprint_for_level(level: int) -> Vector2i:
	var side: int = (2 if level <= 1 else 3) * _fine_footprint_factor
	# Never shrink existing saved footprints or displace a neighboring building.
	return Vector2i(maxi(grid_size.x, side), maxi(grid_size.y, side))

func _apply_footprint_scale() -> void:
	if not sprite or not sprite.texture:
		return
	var image: Image = sprite.texture.get_image()
	if not image:
		return
	var bounds: Rect2i = image.get_used_rect()
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return
	var manager: Variant = _building_manager()
	var tile_width := 64.0
	var tile_height := 32.0
	if manager and manager.world_map:
		tile_width = manager.world_map.tile_width
		tile_height = manager.world_map.tile_height
	# Preserve proportions; keep the tall globe legible rather than squashing it.
	var width: float = tile_width * float(grid_size.x)
	var height: float = tile_height * float(grid_size.y)
	var factor: float = minf(width / float(bounds.size.x), height * 1.8 / float(bounds.size.y))
	sprite.scale = Vector2.ONE * factor

func _recalculate_sprite_offset() -> void:
	if not sprite or not sprite.texture:
		return
	var image: Image = sprite.texture.get_image()
	if not image:
		return
	var bounds: Rect2i = image.get_used_rect()
	var center := Vector2(sprite.texture.get_size()) * 0.5
	var bounds_center_x: float = float(bounds.position.x) + float(bounds.size.x) * 0.5
	sprite.offset = Vector2(center.x - bounds_center_x, center.y - float(bounds.end.y))

const ShopData = preload("res://Scripts/UI/ShopData.gd")
# Slot positions refer to the cropped artwork (top-left origin). These are
# provisional and must be checked on each image in the running game.
const CHAMBER_CENTERS = [
	[Vector2(0.475, 0.34)],
	[Vector2(0.26, 0.33), Vector2(0.74, 0.33)],
	[Vector2(0.50, 0.19), Vector2(0.23, 0.52), Vector2(0.77, 0.52)],
]
var larva_slots: Variant = [{}, {}, {}]
var _larva_read_only := false
var _larva_holder: Node2D

func _ready() -> void:
	super._ready()
	_larva_holder = Node2D.new()
	_larva_holder.name = "LarvaDisplays"
	add_child(_larva_holder)
	_refresh_larva_display()

func serialize_building() -> Dictionary:
	var state := super.serialize_building()
	state["larva_slots"] = larva_slots.duplicate(true) if larva_slots is Array or larva_slots is Dictionary else larva_slots
	return state

func apply_saved_state(state: Dictionary) -> void:
	var raw: Variant = state.get("larva_slots", [{}, {}, {}])
	larva_slots = raw.duplicate(true) if raw is Array or raw is Dictionary else raw
	_larva_read_only = not _valid_larva_slots(larva_slots)
	super.apply_saved_state(state)
	_refresh_larva_display()

func _valid_larva_slots(raw: Variant) -> bool:
	if not raw is Array or raw.size() != 3:
		return false
	for slot in raw:
		if not slot is Dictionary:
			return false
		if not slot.is_empty():
			if not slot.get("id") is String or str(slot.get("id", "")).is_empty():
				return false
			var ready: Variant = slot.get("ready_at")
			if not ready is int and not ready is float:
				return false
			var timestamp: float = float(ready)
			if not is_finite(timestamp) or timestamp <= 0 or timestamp > 1000000000000 or timestamp != floor(timestamp):
				return false
	return true

func _larva_available() -> bool:
	if _larva_read_only or is_ghost or not is_inside_tree() or not GameManager or not SaveManager:
		return false
	var manager: Variant = _building_manager()
	return manager != null and not manager.is_placing and not manager.is_moving and not SaveManager._island_transition_in_progress

func try_add_larva(mutant_id: String) -> Dictionary:
	if not _larva_available():
		return {"ok": false, "reason": "machine unavailable"}
	var template: Dictionary = GameManager.mutant_catalog.get(mutant_id, {})
	var item_id := "larva:" + mutant_id
	var raw_count: Variant = GameManager.inventory.get(item_id, 0)
	if not raw_count is int and not raw_count is float:
		return {"ok": false, "reason": "invalid inventory"}
	var numeric_count: float = float(raw_count)
	if not is_finite(numeric_count) or numeric_count < 1 or numeric_count > 1000000000000 or numeric_count != floor(numeric_count):
		return {"ok": false, "reason": "larva unavailable"}
	if template.is_empty():
		return {"ok": false, "reason": "larva unavailable"}
	var index := -1
	for i in range(current_level):
		if larva_slots[i].is_empty():
			index = i
			break
	if index < 0:
		return {"ok": false, "reason": "all chambers are occupied"}
	var rarity: String = str(template.get("rarity", ""))
	if not ShopData.LARVA_HATCH_HOURS.has(rarity):
		return {"ok": false, "reason": "unknown hatch duration"}
	var previous_inventory: Dictionary = GameManager.inventory.duplicate(true)
	var previous_slots: Array = larva_slots.duplicate(true)
	var count: int = int(numeric_count)
	if count == 1:
		GameManager.inventory.erase(item_id)
	else:
		GameManager.inventory[item_id] = count - 1
	larva_slots[index] = {"id": mutant_id, "ready_at": int(Time.get_unix_time_from_system()) + int(ShopData.LARVA_HATCH_HOURS[rarity]) * 3600}
	if not SaveManager.save_game():
		GameManager.inventory = previous_inventory
		larva_slots = previous_slots
		GameManager.sync_placed_buildings_snapshot()
		return {"ok": false, "reason": "save failed"}
	GameManager.inventory_changed.emit()
	_refresh_larva_display()
	return {"ok": true, "primary_written": SaveManager._last_primary_write_ok}

func try_collect_larva(index: int) -> Dictionary:
	if not _larva_available() or index < 0 or index >= current_level:
		return {"ok": false, "reason": "machine unavailable"}
	var slot: Dictionary = larva_slots[index]
	if slot.is_empty() or int(slot["ready_at"]) > int(Time.get_unix_time_from_system()):
		return {"ok": false, "reason": "not ready"}
	var template: Dictionary = GameManager.mutant_catalog.get(str(slot["id"]), {})
	if template.is_empty():
		return {"ok": false, "reason": "unknown larva identity"}
	var previous_slots: Array = larva_slots.duplicate(true)
	var counter: int = GameManager._mutant_instance_counter
	var mutant: Dictionary = GameManager._create_mutant_instance(template)
	GameManager.owned_mutants.append(mutant)
	larva_slots[index] = {}
	if not SaveManager.save_game():
		GameManager.owned_mutants.pop_back()
		GameManager._mutant_instance_counter = counter
		larva_slots = previous_slots
		GameManager.sync_placed_buildings_snapshot()
		return {"ok": false, "reason": "save failed"}
	GameManager.mutants_inventory_changed.emit()
	_refresh_larva_display()
	preload("res://Scripts/UI/VFXOneShot.gd").world_breeding(self, 7)
	return {"ok": true, "primary_written": SaveManager._last_primary_write_ok}

func _apply_level_visuals() -> void:
	super._apply_level_visuals()
	_refresh_larva_display()

func set_ghost_mode(ghost_active: bool, valid: bool = true) -> void:
	super.set_ghost_mode(ghost_active, valid)
	if _larva_holder:
		_larva_holder.visible = not ghost_active
		if not ghost_active:
			_refresh_larva_display()

func _refresh_larva_display() -> void:
	if not _larva_holder or not sprite or not sprite.texture:
		return
	for child in _larva_holder.get_children():
		_larva_holder.remove_child(child)
		child.queue_free()
	_larva_holder.visible = not is_ghost
	if _larva_read_only:
		return
	var image_size: Vector2 = sprite.texture.get_size()
	var centers: Array = CHAMBER_CENTERS[clampi(current_level - 1, 0, 2)]
	for i in range(centers.size()):
		var slot: Dictionary = larva_slots[i]
		if slot.is_empty():
			continue
		var art := ""
		for entry in ShopData.MUTANT_CARDS:
			if str(entry.get("id", "")) == str(slot.get("id", "")):
				art = str(entry.get("larva", ""))
				break
		var path := "res://Assets/UI/Theme/" + art
		if art.is_empty() or not ResourceLoader.exists(path):
			continue
		var larva := Sprite2D.new()
		larva.texture = load(path) as Texture2D
		var rect: Rect2i = larva.texture.get_image().get_used_rect()
		if rect.size.x <= 0 or rect.size.y <= 0:
			continue
		var chamber_width: float = image_size.x * (0.46 if current_level == 1 else 0.25)
		var factor: float = chamber_width * sprite.scale.x / float(maxi(rect.size.x, rect.size.y))
		larva.scale = Vector2.ONE * factor
		larva.position = (centers[i] * image_size - image_size * 0.5 + sprite.offset) * sprite.scale
		larva.flip_h = sprite.flip_h
		if sprite.flip_h:
			larva.position.x = -larva.position.x
		_larva_holder.add_child(larva)
