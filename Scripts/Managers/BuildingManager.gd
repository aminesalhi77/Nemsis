extends Node2D
class_name BuildingManager

const HabitatPurchaseRules = preload("res://Scripts/World/HabitatPurchaseRules.gd")
const HabitatBuildingScript = preload("res://Scripts/World/MutantHabitatBuilding.gd")
const StorageRules = preload("res://Scripts/World/BuildingStorageRules.gd")

signal grid_entities_changed()

@export var world_map: WorldMap
@export var buildings_container: Node2D

var placed_buildings: Dictionary = {} # Vector2i -> Node2D (Building or Obstacle)

var current_ghost: Building = null
var is_placing: bool = false
var is_moving: bool = false
var moving_building_origin: Vector2i = Vector2i.ZERO
var moving_original_rotation: int = 0
var moving_original_size: Vector2i = Vector2i.ONE
var last_hovered_grid: Vector2i = Vector2i(-9999, -9999)

func _ready() -> void:
	if not world_map:
		world_map = get_parent() as WorldMap
	if not buildings_container:
		buildings_container = Node2D.new()
		buildings_container.name = "BuildingsContainer"
		buildings_container.y_sort_enabled = true
		world_map.add_child.call_deferred(buildings_container)

func _process(_delta: float) -> void:
	if (is_placing or is_moving) and current_ghost and world_map:
		if world_map.is_ui_modal_open():
			return
		var mouse_pos: Vector2 = world_map.get_local_mouse_position()
		var grid_pos: Vector2i = world_map.world_to_map(mouse_pos)
		if grid_pos != last_hovered_grid:
			last_hovered_grid = grid_pos
			_update_ghost_position(grid_pos)

func _unhandled_input(event: InputEvent) -> void:
	if world_map and world_map.is_ui_modal_open():
		return

	if is_placing or is_moving:
		# Press 'R' to rotate buildings 90 degrees before placing them!
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
			if current_ghost:
				current_ghost.rotate_90()
				if AudioManager:
					AudioManager.play_button_click()
				_update_ghost_position(last_hovered_grid)
				get_viewport().set_input_as_handled()
				return

		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_try_place_building()
				get_viewport().set_input_as_handled()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				cancel_placement()
				get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			cancel_placement()
			get_viewport().set_input_as_handled()
	else:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if world_map:
				var mouse_pos: Vector2 = world_map.get_local_mouse_position()
				var grid_pos: Vector2i = world_map.world_to_map(mouse_pos)
				if placed_buildings.has(grid_pos):
					var entity: Node = placed_buildings[grid_pos]
					if entity is Building:
						_on_building_clicked(entity as Building)
					elif entity is Obstacle:
						_on_obstacle_clicked(entity as Obstacle)
					get_viewport().set_input_as_handled()
				else:
					_close_building_info_panel()

func _on_building_clicked(clicked_building: Building) -> void:
	if not clicked_building:
		return
	if AudioManager:
		AudioManager.play_button_click()

	clicked_building.play_selection_pop()

	var panel: BuildingInfoPanel = _get_building_info_panel()
	if panel:
		panel.open_panel(clicked_building)

func _on_obstacle_clicked(clicked_obstacle: Obstacle) -> void:
	if not clicked_obstacle:
		return
	if AudioManager:
		AudioManager.play_button_click()
	var panel: BuildingInfoPanel = _get_building_info_panel()
	if panel:
		panel.open_obstacle_panel(clicked_obstacle)

func _get_building_info_panel() -> BuildingInfoPanel:
	if not world_map:
		return null
	var hud: Node = world_map.get_node_or_null("CanvasLayer")
	if hud:
		return hud.get_node_or_null("BuildingInfoPanel") as BuildingInfoPanel
	return null

func _close_building_info_panel() -> void:
	var panel: BuildingInfoPanel = _get_building_info_panel()
	if panel and panel.visible:
		panel.close_panel()

func register_obstacle(obstacle: Obstacle, cell: Vector2i) -> bool:
	if not obstacle or not world_map or not buildings_container:
		return false
	if not world_map.is_footprint_on_map(cell, Vector2i.ONE):
		return false
	if placed_buildings.has(cell):
		return false

	var world_pos: Vector2 = world_map.map_to_world(cell)
	obstacle.setup(obstacle.obstacle_type, cell, world_pos)
	buildings_container.add_child(obstacle)
	placed_buildings[cell] = obstacle
	if not obstacle.cleared.is_connected(_on_obstacle_cleared):
		obstacle.cleared.connect(_on_obstacle_cleared)
	grid_entities_changed.emit()
	return true

func _on_obstacle_cleared(_obs: Obstacle, cell: Vector2i) -> void:
	if placed_buildings.get(cell, null) == _obs:
		placed_buildings.erase(cell)
	grid_entities_changed.emit()
	if SaveManager:
		SaveManager.save_game()

func serialize_obstacles() -> Array:
	# The grounded map hides old blockers without destroying their saved data.
	if world_map and world_map.archives_legacy_obstacles():
		return GameManager.saved_obstacles_snapshot.duplicate(true)
	var result: Array = []
	var seen: Dictionary = {}
	for cell in placed_buildings.keys():
		var ent: Node = placed_buildings[cell]
		if ent is Obstacle and is_instance_valid(ent) and not seen.has(ent):
			seen[ent] = true
			var obs: Obstacle = ent as Obstacle
			result.append({
				"x": obs.grid_position.x,
				"y": obs.grid_position.y,
				"type": int(obs.obstacle_type),
				"cost": obs.clear_cost
			})
	return result

func restore_saved_world(saved_buildings: Array, saved_obstacles: Array) -> void:
	for b_dict in saved_buildings:
		if not (b_dict is Dictionary):
			continue
		var s_path: String = str(b_dict.get("scene_path", ""))
		if s_path == "" or not ResourceLoader.exists(s_path):
			s_path = "res://Scenes/Buildings/%s.tscn" % str(b_dict.get("building_name", "GoldMine"))
		if not ResourceLoader.exists(s_path):
			continue

		var packed: PackedScene = load(s_path) as PackedScene
		if not packed:
			continue
		var inst: Building = packed.instantiate() as Building
		if not inst:
			continue
		inst.scene_path_override = s_path
		buildings_container.add_child(inst)
		inst.apply_saved_state(b_dict)

		var g_pos := Vector2i(int(b_dict.get("grid_x", 0)), int(b_dict.get("grid_y", 0)))
		var world_pos: Vector2 = _calculate_footprint_center(g_pos, inst.grid_size)
		inst.set_grid_position(g_pos, world_pos)
		inst.set_ghost_mode(false)
		_occupy_footprint(g_pos, inst.grid_size, inst)

	for o_dict in saved_obstacles:
		if not (o_dict is Dictionary):
			continue
		var cell := Vector2i(int(o_dict.get("x", 0)), int(o_dict.get("y", 0)))
		var obs := Obstacle.new()
		obs.name = "Obstacle_%d_%d" % [cell.x, cell.y]
		obs.obstacle_type = int(o_dict.get("type", 0)) as Obstacle.ObstacleType
		obs.clear_cost = int(o_dict.get("cost", 50))
		register_obstacle(obs, cell)

	GameManager.recalculate_vault_capacity()
	GameManager.notify_builder_state_changed()
	grid_entities_changed.emit()

func start_placement(building_scene: PackedScene, cost_paid: int = 0, initial_level: int = 1) -> void:
	cancel_placement()
	_close_building_info_panel()
	if not building_scene:
		return

	current_ghost = building_scene.instantiate() as Building
	if not current_ghost:
		push_error("Provided PackedScene does not inherit from Building!")
		return

	# Higher-level direct purchase is only supported for the reviewed habitat
	# scenes. Configure the footprint before entering the tree and previewing;
	# no upgrade side effects, builder use, payment or signals occur here.
	if initial_level != 1:
		if current_ghost.get_script() != HabitatBuildingScript or not HabitatPurchaseRules.is_habitat(current_ghost.building_name) or initial_level < 2 or initial_level > 3:
			current_ghost.free()
			current_ghost = null
			return
		current_ghost.current_level = initial_level
		current_ghost.grid_size = current_ghost.footprint_for_level(initial_level)
		for _step in range(initial_level - 1):
			current_ghost.upgrade_cost = int(round(float(current_ghost.upgrade_cost) * 1.6))

	# Mark before entering the tree so registration never treats an unplaced
	# preview as a real building (town hall unlocks, income, saves, etc.).
	current_ghost.is_ghost = true
	current_ghost.scene_path_override = building_scene.resource_path
	current_ghost.set_meta("placement_cost_paid", cost_paid)
	buildings_container.add_child(current_ghost)
	is_placing = true
	is_moving = false

	var mouse_pos: Vector2 = world_map.get_local_mouse_position()
	var grid_pos: Vector2i = world_map.world_to_map(mouse_pos)
	last_hovered_grid = grid_pos
	_update_ghost_position(grid_pos)
	_set_placement_controls(true)

func pick_up_building(building_to_move: Building) -> void:
	if not building_to_move or is_placing or is_moving:
		return

	cancel_placement()
	_close_building_info_panel()

	current_ghost = building_to_move
	moving_building_origin = building_to_move.grid_position
	moving_original_rotation = building_to_move.rotation_steps
	moving_original_size = building_to_move.grid_size

	_clear_footprint(moving_building_origin, building_to_move.grid_size, building_to_move)

	is_moving = true
	is_placing = false

	var mouse_pos: Vector2 = world_map.get_local_mouse_position()
	var grid_pos: Vector2i = world_map.world_to_map(mouse_pos)
	last_hovered_grid = grid_pos
	_update_ghost_position(grid_pos)
	_set_placement_controls(true)

func cancel_placement() -> void:
	if is_moving and current_ghost:
		current_ghost.visible = true
		current_ghost.rotation_steps = moving_original_rotation
		current_ghost.grid_size = moving_original_size
		current_ghost._apply_rotation_visuals()
		var world_pos: Vector2 = _calculate_footprint_center(moving_building_origin, current_ghost.grid_size)
		current_ghost.set_grid_position(moving_building_origin, world_pos)
		current_ghost.set_ghost_mode(false)
		_occupy_footprint(moving_building_origin, current_ghost.grid_size, current_ghost)
	elif current_ghost:
		var refund: int = int(current_ghost.get_meta("placement_cost_paid", 0))
		if refund > 0:
			GameManager.add_gold(refund, false)
		current_ghost.queue_free()

	current_ghost = null
	is_placing = false
	is_moving = false
	last_hovered_grid = Vector2i(-9999, -9999)
	if world_map:
		world_map.clear_placement_footprint_preview()
	_set_placement_controls(false)

func _set_placement_controls(active: bool) -> void:
	if not world_map:
		return
	var hud: Node = world_map.get_node_or_null("CanvasLayer")
	if hud and hud.has_method("set_build_placement_active"):
		hud.call("set_build_placement_active", active)

func _update_ghost_position(grid_pos: Vector2i) -> void:
	if not current_ghost or not world_map:
		return

	var on_map: bool = world_map.is_footprint_on_map(grid_pos, Vector2i.ONE)
	if not on_map and world_map._island_placement_adapter:
		_update_spacing_hint(false, false)
		current_ghost.visible = false
		current_ghost.set_grid_position(grid_pos, current_ghost.position)
		current_ghost.set_ghost_mode(true, false)
		world_map.set_placement_footprint_preview(grid_pos, current_ghost.grid_size, false)
		return
	current_ghost.visible = true
	var is_valid: bool = can_place_building(grid_pos, current_ghost.grid_size)
	var crowded: bool = is_valid and _has_nearby_building(grid_pos, current_ghost.grid_size)
	_update_spacing_hint(is_valid, crowded)
	var world_pos: Vector2 = _calculate_footprint_center(grid_pos, current_ghost.grid_size)

	current_ghost.set_grid_position(grid_pos, world_pos)
	current_ghost.set_ghost_mode(true, is_valid)
	world_map.set_placement_footprint_preview(grid_pos, current_ghost.grid_size, is_valid, crowded)

# Guidance only: allow close placement so existing bases, upgrades and limited
# island capacity are not silently invalidated. The moving building is removed
# from occupancy before this check.
func _has_nearby_building(origin: Vector2i, size: Vector2i) -> bool:
	if current_ghost and current_ghost.building_name == "CityPath":
		return false
	var gap: int = 2 if GameManager and GameManager.world_layout == "floating_islands_v2" else 1
	for x in range(origin.x - gap, origin.x + size.x + gap):
		for y in range(origin.y - gap, origin.y + size.y + gap):
			if x >= origin.x and x < origin.x + size.x and y >= origin.y and y < origin.y + size.y:
				continue
			var entity: Variant = placed_buildings.get(Vector2i(x, y))
			if is_instance_valid(entity) and entity is Building and entity != current_ghost and entity.building_name != "CityPath":
				return true
	return false

func _update_spacing_hint(valid: bool, crowded: bool) -> void:
	var hud: Node = world_map.get_node_or_null("CanvasLayer") if world_map else null
	if hud and hud.has_method("set_build_placement_spacing"):
		hud.call("set_build_placement_spacing", valid, crowded)

func _try_place_building() -> void:
	if not current_ghost:
		return

	var target_grid: Vector2i = current_ghost.grid_position
	var b_size: Vector2i = current_ghost.grid_size

	if can_place_building(target_grid, b_size):
		var placed_ref: Building = current_ghost
		var was_new_placement: bool = is_placing
		var restoring: bool = was_new_placement and placed_ref.has_meta("stored_identity")
		var repeat_path: bool = was_new_placement and not restoring and placed_ref.building_name == "CityPath"
		# No purchase or inventory mutation occurs for an invalid location,
		# cancellation, or moving a building that is already on the map.
		if restoring and not _commit_stored_placement(placed_ref):
			GameManager.purchase_failed.emit("Could not save placement; the building remains in inventory.")
			return
		if was_new_placement and placed_ref.has_meta("purchase_scene"):
			if not _finalize_build_purchase(placed_ref):
				return
		placed_ref.set_ghost_mode(false)
		_occupy_footprint(target_grid, b_size, placed_ref)

		current_ghost = null
		is_placing = false
		is_moving = false
		last_hovered_grid = Vector2i(-9999, -9999)
		if world_map:
			world_map.clear_placement_footprint_preview()
		if AudioManager:
			AudioManager.play_building_place()
		if restoring:
			GameManager.recalculate_vault_capacity()
			GameManager.notify_builder_state_changed()
			GameManager.inventory_changed.emit()
			GameManager.buildings_updated.emit()
			if not SaveManager._last_primary_write_ok:
				GameManager.purchase_failed.emit("Placed on the backup save; the primary save needs attention.")
		elif was_new_placement:
			GameManager.notify_building_placed(placed_ref)
			placed_ref.play_library_construction()
		elif SaveManager:
			SaveManager.save_game()
		_set_placement_controls(false)
		grid_entities_changed.emit()
		if repeat_path:
			_continue_city_path_placement()

func _continue_city_path_placement() -> void:
	var scene: PackedScene = load("res://Scenes/Buildings/CityPath.tscn") as PackedScene
	if not scene:
		return
	start_placement(scene)
	if current_ghost:
		current_ghost.set_meta("purchase_scene", "CityPath")
		current_ghost.set_meta("purchase_level", 1)
		current_ghost.set_meta("purchase_cost", 0)
		current_ghost.set_meta("purchase_inventory_item", "")

func _finalize_build_purchase(ghost: Building) -> bool:
	var scene_name: String = str(ghost.get_meta("purchase_scene", ""))
	var item_id: String = str(ghost.get_meta("purchase_inventory_item", ""))
	var cost: int = int(ghost.get_meta("purchase_cost", 0))
	var purchase_level: int = int(ghost.get_meta("purchase_level", 1))
	# Recheck everything that could change while the player is positioning.
	if scene_name.is_empty() or cost < 0:
		GameManager.purchase_failed.emit("This building is unavailable.")
		return false
	if HabitatPurchaseRules.is_habitat(scene_name):
		if ghost.get_script() != HabitatBuildingScript or ghost.building_name != scene_name or ghost.current_level != purchase_level or cost != HabitatPurchaseRules.price(scene_name, purchase_level) or purchase_level < 1 or purchase_level > 3:
			GameManager.purchase_failed.emit("This habitat purchase is invalid.")
			return false
		if not bool(ghost.call("has_usable_habitat_identity")):
			GameManager.purchase_failed.emit("This habitat could not be safely identified. Cancel placement and try again.")
			return false
		if not item_id.is_empty() and (purchase_level != 1 or item_id != "building:" + scene_name):
			GameManager.purchase_failed.emit("Stored habitats are level 1 only.")
			return false
	elif purchase_level != 1:
		GameManager.purchase_failed.emit("This building level is unavailable.")
		return false
	# Recheck shared habitat and per-type limits immediately before payment.
	var built: int = GameManager.get_shop_owned_building_count(scene_name)
	var limit: int = GameManager.get_shop_building_limit(scene_name)
	if built >= limit:
		GameManager.purchase_failed.emit("Building limit reached for this Town Hall level.")
		return false
	if scene_name != "TownHall" and not GameManager.has_placed_town_hall():
		GameManager.purchase_failed.emit("Place your Town Hall first.")
		return false
	if GameManager.get_required_th_for_building(scene_name) > GameManager.get_town_hall_level():
		GameManager.purchase_failed.emit("Your Town Hall level is too low.")
		return false
	if not item_id.is_empty():
		if not GameManager.consume_stored_building(item_id):
			GameManager.purchase_failed.emit("This stored building is no longer available.")
			return false
	elif cost > 0 and not GameManager.spend_gold(cost):
		return false
	return true

## Validate twice: once for the action affordance, again just before commit.
func storage_preflight(building: Building) -> Dictionary:
	if not is_instance_valid(building) or building.is_queued_for_deletion() or not is_instance_valid(buildings_container) or building.get_parent() != buildings_container:
		return {"ok": false, "reason": "Building is unavailable."}
	if not SaveManager or SaveManager._island_transition_in_progress or SaveManager._save_recovery_blocked or SaveManager._fine_grid_reload_pending:
		return {"ok": false, "reason": "Saving is currently unavailable."}
	if not GameManager.stored_buildings is Array:
		return {"ok": false, "reason": "Stored building data needs review."}
	if building.building_name.to_lower().replace(" ", "") == "builderhut":
		if GameManager.builders_total <= 1 or GameManager.get_builders_available() <= 0:
			return {"ok": false, "reason": "An idle builder is required to store this hut."}
	var identity_read_only := false
	if building.has_method("try_assign_mutant"):
		identity_read_only = not building.has_method("has_usable_habitat_identity") or not bool(building.call("has_usable_habitat_identity"))
	if building.grid_size.x <= 0 or building.grid_size.y <= 0:
		return {"ok": false, "reason": "Invalid building footprint."}
	var state: Dictionary = building.serialize_building()
	var result: Dictionary = StorageRules.check(state, building.is_ghost, is_placing or is_moving, identity_read_only)
	if not result.get("ok", false):
		return result
	if not ResourceLoader.exists(str(state.get("scene_path", ""))):
		return {"ok": false, "reason": "Building scene is unavailable."}
	for x in range(building.grid_position.x, building.grid_position.x + building.grid_size.x):
		for y in range(building.grid_position.y, building.grid_position.y + building.grid_size.y):
			if placed_buildings.get(Vector2i(x, y)) != building:
				return {"ok": false, "reason": "Building footprint needs review."}
	var stored_ids := {}
	for entry in GameManager.stored_buildings:
		if not entry is Dictionary or not entry.get("storage_id") is String or entry.storage_id.is_empty() or not entry.get("building") is Dictionary:
			return {"ok": false, "reason": "Stored building data needs review."}
		if stored_ids.has(entry.storage_id):
			return {"ok": false, "reason": "Duplicate storage identity needs review."}
		stored_ids[entry.storage_id] = true
		if building.has_method("try_assign_mutant") and state.get("habitat_id") == entry.building.get("habitat_id"):
			return {"ok": false, "reason": "Habitat identity is already stored."}
	return {"ok": true}

## The save commits the snapshot and stored record together. Occupancy is not
## touched until at least one save copy succeeds; total failure rolls back.
func store_building(building: Building) -> Dictionary:
	var checked: Dictionary = storage_preflight(building)
	if not checked.get("ok", false):
		return checked
	var token := Crypto.new().generate_random_bytes(16)
	if token.size() != 16:
		return {"ok": false, "reason": "Could not create a storage identity."}
	var identity := token.hex_encode()
	for entry in GameManager.stored_buildings:
		if entry.storage_id == identity:
			return {"ok": false, "reason": "Storage identity collision; try again."}
	var previous: Array = GameManager.stored_buildings.duplicate(true)
	var original: Dictionary = building.serialize_building()
	var previous_builders: int = GameManager.builders_total
	if building.building_name.to_lower().replace(" ", "") == "builderhut":
		GameManager.builders_total -= 1
	GameManager.stored_buildings.append({"storage_id": identity, "building": original, "is_decoration": building.is_decoration or building.building_name == "CityPath", "world_layout": GameManager.world_layout})
	building.set_ghost_mode(true, false)
	if not SaveManager.save_game():
		GameManager.stored_buildings = previous
		GameManager.builders_total = previous_builders
		building.set_ghost_mode(false)
		GameManager.sync_placed_buildings_snapshot()
		return {"ok": false, "reason": "Save failed; the building remains on the map."}
	_clear_footprint(building.grid_position, building.grid_size, building)
	building.queue_free()
	GameManager.recalculate_vault_capacity()
	GameManager.notify_builder_state_changed()
	GameManager.inventory_changed.emit()
	grid_entities_changed.emit()
	return {"ok": true, "primary_written": SaveManager._last_primary_write_ok}

func _stored_entry_index(identity: String) -> int:
	if identity.is_empty() or not GameManager.stored_buildings is Array:
		return -1
	var index := -1
	for i in range(GameManager.stored_buildings.size()):
		var entry: Variant = GameManager.stored_buildings[i]
		if not entry is Dictionary or not entry.get("storage_id") is String or not entry.get("building") is Dictionary:
			return -1
		if entry.storage_id == identity:
			if index >= 0:
				return -1
			index = i
	return index

## Preview never consumes the record. Cancel and invalid positions are harmless.
func start_stored_placement(identity: String) -> bool:
	if is_placing or is_moving or not SaveManager or SaveManager._island_transition_in_progress or SaveManager._save_recovery_blocked or SaveManager._fine_grid_reload_pending:
		return false
	var index := _stored_entry_index(identity)
	if index < 0:
		return false
	var entry: Dictionary = GameManager.stored_buildings[index]
	if str(entry.get("world_layout", "")) != GameManager.world_layout:
		GameManager.purchase_failed.emit("Stored building belongs to a different map layout.")
		return false
	var record: Dictionary = entry.building
	if not StorageRules.check(record, false, false).get("ok", false):
		return false
	var scene_path := str(record.get("scene_path", ""))
	if not ResourceLoader.exists(scene_path):
		return false
	var packed := load(scene_path) as PackedScene
	if not packed:
		return false
	start_placement(packed)
	if not current_ghost:
		return false
	current_ghost.apply_saved_state(record)
	current_ghost._apply_rotation_visuals()
	if current_ghost.building_name != str(record.get("building_name", "")):
		cancel_placement()
		return false
	if current_ghost.has_method("try_assign_mutant") and not bool(current_ghost.call("has_usable_habitat_identity")):
		cancel_placement()
		return false
	current_ghost.set_meta("stored_identity", identity)
	_update_ghost_position(last_hovered_grid)
	return true

func _commit_stored_placement(ghost: Building) -> bool:
	var identity := str(ghost.get_meta("stored_identity", ""))
	var index := _stored_entry_index(identity)
	if index < 0 or not SaveManager or SaveManager._island_transition_in_progress:
		return false
	var entry: Dictionary = GameManager.stored_buildings[index]
	var record: Dictionary = entry.building
	if str(entry.get("world_layout", "")) != GameManager.world_layout or not StorageRules.check(record, false, false).get("ok", false):
		return false
	if ghost.scene_path_override != str(record.get("scene_path", "")) or ghost.building_name != str(record.get("building_name", "")):
		return false
	var preview: Dictionary = ghost.serialize_building()
	var expected_size := Vector2i(int(record.size_x), int(record.size_y))
	var turn_delta := posmod(ghost.rotation_steps - int(record.rotation_steps), 4)
	if turn_delta % 2 == 1:
		expected_size = Vector2i(expected_size.y, expected_size.x)
	if ghost.grid_size != expected_size:
		return false
	for key in ["current_level", "stored_gold", "max_storage", "income", "upgrade_cost", "is_upgrading", "habitat_id", "habitat_gene", "habitat_slots", "fine_footprint_factor"]:
		if record.has(key) != preview.has(key) or (record.has(key) and record[key] != preview[key]):
			return false
	# Older stored records predate maintenance; their implicit condition is full.
	if int(record.get("maintenance_condition", 100)) != int(preview.get("maintenance_condition", 100)):
		return false
	if ghost.has_method("try_assign_mutant"):
		if not bool(ghost.call("has_usable_habitat_identity")):
			return false
		for i in range(GameManager.stored_buildings.size()):
			if i != index and GameManager.stored_buildings[i].building.get("habitat_id") == record.get("habitat_id"):
				return false
	var previous: Array = GameManager.stored_buildings.duplicate(true)
	var previous_builders: int = GameManager.builders_total
	if ghost.building_name.to_lower().replace(" ", "") == "builderhut":
		if previous_builders >= 1000000:
			return false
		GameManager.builders_total += 1
	GameManager.stored_buildings.remove_at(index)
	ghost.set_ghost_mode(false)
	if not SaveManager.save_game():
		GameManager.stored_buildings = previous
		GameManager.builders_total = previous_builders
		ghost.set_ghost_mode(true, true)
		GameManager.sync_placed_buildings_snapshot()
		return false
	return true

## Remove a user-placed path only after a save records its absence. On failure,
## restore visibility and snapshot without changing occupancy.
func remove_city_path(building: Building) -> bool:
	if not is_instance_valid(building) or building.building_name != "CityPath" or is_placing or is_moving or not SaveManager:
		return false
	if placed_buildings.get(building.grid_position) != building:
		return false
	building.set_ghost_mode(true, false)
	if not SaveManager.save_game():
		building.set_ghost_mode(false)
		GameManager.sync_placed_buildings_snapshot()
		return false
	_clear_footprint(building.grid_position, building.grid_size, building)
	building.queue_free()
	grid_entities_changed.emit()
	return true

func can_place_building(start_grid: Vector2i, size: Vector2i) -> bool:
	if not world_map:
		return false

	if not world_map.is_footprint_on_map(start_grid, size):
		return false
	for x in range(start_grid.x, start_grid.x + size.x):
		for y in range(start_grid.y, start_grid.y + size.y):
			var check_pos := Vector2i(x, y)
			if placed_buildings.has(check_pos):
				return false
	return true

# Check the complete target area while allowing this building's current cells.
# Expansion keeps its origin, never displaces another entity, and updates the
# occupied grid and visual anchor atomically on the main thread.
func can_expand_building(building: Building, target_size: Vector2i) -> bool:
	if not world_map or not building or building.is_ghost or is_moving:
		return false
	if not world_map.is_footprint_on_map(building.grid_position, target_size):
		return false
	for x in range(building.grid_position.x, building.grid_position.x + target_size.x):
		for y in range(building.grid_position.y, building.grid_position.y + target_size.y):
			var cell := Vector2i(x, y)
			var occupant: Variant = placed_buildings.get(cell, null)
			if occupant != null and occupant != building:
				return false
	return true

func expand_building(building: Building, target_size: Vector2i) -> bool:
	if not can_expand_building(building, target_size):
		return false
	_clear_footprint(building.grid_position, building.grid_size, building)
	building.grid_size = target_size
	_occupy_footprint(building.grid_position, target_size, building)
	building.set_grid_position(building.grid_position, _calculate_footprint_center(building.grid_position, target_size))
	building.set_ghost_mode(false)
	grid_entities_changed.emit()
	return true

func _occupy_footprint(start_grid: Vector2i, size: Vector2i, building: Building) -> void:
	for x in range(start_grid.x, start_grid.x + size.x):
		for y in range(start_grid.y, start_grid.y + size.y):
			placed_buildings[Vector2i(x, y)] = building

func _clear_footprint(start_grid: Vector2i, size: Vector2i, building: Building) -> void:
	for x in range(start_grid.x, start_grid.x + size.x):
		for y in range(start_grid.y, start_grid.y + size.y):
			var check_pos := Vector2i(x, y)
			if placed_buildings.get(check_pos, null) == building:
				placed_buildings.erase(check_pos)

func _calculate_footprint_center(start_grid: Vector2i, size: Vector2i) -> Vector2:
	return world_map.footprint_anchor(start_grid, size)
