extends Node2D
class_name Building

const LibraryVFX = preload("res://Scripts/UI/VFXOneShot.gd")
const LevelUpVFXScript = preload("res://Scripts/Managers/LevelUpVFX.gd")
const GroundShadowScript = preload("res://Scripts/Managers/BuildingGroundShadow.gd")
const IslandLightMaterial: ShaderMaterial = preload("res://Assets/Materials/BuildingIslandLight.tres")
# Visual-only scales; grid footprints and serialized positions stay intact.
const WORLD_SPRITE_SCALE: float = 1.4
const ISLAND_SPRITE_SCALE: float = 1.05
const FINE_ISLAND_SPRITE_SCALE: float = ISLAND_SPRITE_SCALE * 0.5
const ISLAND_SHADOW_SCALE: float = ISLAND_SPRITE_SCALE / WORLD_SPRITE_SCALE
# Sized against each level's artwork. Levels 8–10 are the largest complexes.
const GROWING_FOOTPRINTS: Dictionary = {
	"townhall": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4],
	"goldmine": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4],
	"goldvault": [2, 2, 2, 3, 3, 3, 3, 4, 4, 4],
}

signal upgraded(building: Building, new_level: int)
signal upgrade_started(building: Building, duration_sec: float)
signal storage_changed(stored_gold: int, max_storage: int)
signal gold_collected(amount: int)

@export var building_name: String = "Basic Building"
@export var grid_size: Vector2i = Vector2i(1, 1) # E.g., 4x4 for Town Hall
@export var building_data: Dictionary = {}

@export_group("Economy, Vault & Style")
@export var base_income_per_tick: int = -1
@export var stored_gold: int = 0
@export var max_storage: int = 200
@export var vault_capacity_bonus: int = 0
@export var style_bonus: int = 0
@export var is_decoration: bool = false

@export_group("Upgrade & Timer Settings")
@export var current_level: int = 1
@export var max_level: int = 3
@export var upgrade_cost: int = 500
@export var level_textures: Array[Texture2D] = []

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D

var grid_position: Vector2i = Vector2i.ZERO
var rotation_steps: int = 0 # 0, 1, 2, 3 (90-degree increments via 'R')
var is_ghost: bool = false
# Optional, non-punitive Gold Mine maintenance: does not affect yield.
var maintenance_condition: int = 100
var is_upgrading: bool = false
var upgrade_time_remaining: float = 0.0
var scene_path_override: String = ""

var _storage_badge: Label = null
var _timer_badge: Label = null
# 2 only for an explicitly converted v1 footprint; fresh v2 and all v1 use 1.
var _fine_footprint_factor: int = 1
var _base_sprite_scale: Vector2 = Vector2.ONE
var _waiting_for_space: bool = false
var _ground_shadow: Variant = null
var _selection_tween: Tween
var _selection_base_scale: Vector2

const DEFAULT_STATS: Dictionary = {
	"townhall": {"income": 35, "storage": 500, "vault": 1500, "style": 10},
	"goldmine": {"income": 25, "storage": 300, "vault": 0, "style": 10},
	"goldvault": {"income": 0, "storage": 0, "vault": 4000, "style": 12},
	"marketplace": {"income": 20, "storage": 260, "vault": 500, "style": 10},
	"manawell": {"income": 20, "storage": 250, "vault": 0, "style": 10},
	"lavadragonlair": {"income": 18, "storage": 240, "vault": 0, "style": 12},
	"coralreeftemple": {"income": 18, "storage": 240, "vault": 0, "style": 12},
	"lushforest": {"income": 18, "storage": 240, "vault": 0, "style": 12},
	"aviary": {"income": 18, "storage": 240, "vault": 0, "style": 12},
	"dnasplicer": {"income": 12, "storage": 200, "vault": 0, "style": 15},
	"militarybarracks": {"income": 8, "storage": 150, "vault": 0, "style": 10},
	"blacksmith": {"income": 10, "storage": 160, "vault": 0, "style": 10},
	"defensetower": {"income": 5, "storage": 120, "vault": 0, "style": 10},
	"imperialstatue": {"income": 0, "storage": 0, "vault": 0, "style": 20},
	"crystalfont": {"income": 0, "storage": 0, "vault": 0, "style": 30}
}

func _ready() -> void:
	if sprite:
		var art_scale: float = ISLAND_SPRITE_SCALE if _on_floating_islands() else WORLD_SPRITE_SCALE
		if GameManager and GameManager.world_layout == "floating_islands_v2":
			art_scale = FINE_ISLAND_SPRITE_SCALE
		sprite.scale *= art_scale
		_base_sprite_scale = sprite.scale
		_setup_island_lighting()
	if scene_file_path != "":
		scene_path_override = scene_file_path
	_initialize_economy_defaults()
	_setup_ground_shadow()
	_setup_overhead_badges()
	_apply_level_visuals()
	refresh_faction_tint()
	if GameManager and not GameManager.faction_changed.is_connected(_on_faction_changed):
		GameManager.faction_changed.connect(_on_faction_changed)
	GameManager.register_building(self)

func play_library_construction() -> void:
	if not is_ghost and not is_decoration:
		LibraryVFX.world_building(self, 0)

func _setup_ground_shadow() -> void:
	_ground_shadow = GroundShadowScript.new()
	_ground_shadow.name = "GroundShadow"
	_ground_shadow.z_index = -1
	add_child(_ground_shadow)
	_update_ground_shadow()

func _update_ground_shadow() -> void:
	if not _ground_shadow:
		return
	var tile_size := Vector2(64.0, 64.0 * 380.0 / 552.0)
	var manager: Variant = _building_manager()
	if manager and manager.world_map:
		tile_size = Vector2(manager.world_map.tile_width, manager.world_map.tile_height)
	var shadow_scale: float = ISLAND_SHADOW_SCALE if _on_floating_islands() else 1.0
	_ground_shadow.configure(grid_size, tile_size, shadow_scale)
	_ground_shadow.visible = not is_ghost

func _on_faction_changed(_new_faction: String) -> void:
	refresh_faction_tint()

func is_town_hall() -> bool:
	return building_name.to_lower().replace(" ", "") == "townhall"

func _on_floating_islands() -> bool:
	return GameManager != null and GameManager.world_layout in ["floating_islands_v1", "floating_islands_v2"]

func _setup_island_lighting() -> void:
	# Never replace a scene's own material or change badges/shadows. This shared
	# material has no per-building uniforms and only affects the island world.
	if _on_floating_islands() and sprite.material == null and not sprite.use_parent_material:
		sprite.material = IslandLightMaterial

func refresh_faction_tint() -> void:
	# Keep this API for faction-change callers, but don't recolor an entire
	# building. Faction data remains unchanged; placement ghosts keep feedback.
	if not is_ghost:
		modulate = Color.WHITE

func _exit_tree() -> void:
	GameManager.unregister_building(self)

func _process(delta: float) -> void:
	if is_upgrading and not is_ghost:
		upgrade_time_remaining = maxf(0.0, upgrade_time_remaining - delta)
		if upgrade_time_remaining <= 0.0:
			_complete_upgrade()
		else:
			_update_overhead_badges()

func _initialize_economy_defaults() -> void:
	var key: String = building_name.to_lower().replace(" ", "")
	var cfg: Dictionary = DEFAULT_STATS.get(key, {"income": 10, "storage": 200, "vault": 0, "style": 10})

	if not building_data.has("income"):
		if base_income_per_tick >= 0:
			building_data["income"] = base_income_per_tick
		else:
			building_data["income"] = int(cfg["income"])

	if max_storage == 200 and int(cfg["storage"]) != 200:
		max_storage = int(cfg["storage"])
	if vault_capacity_bonus == 0 and int(cfg["vault"]) > 0:
		vault_capacity_bonus = int(cfg["vault"])
	if style_bonus == 0:
		style_bonus = int(cfg["style"])

func _setup_overhead_badges() -> void:
	_storage_badge = get_node_or_null("StorageBadge") as Label
	if not _storage_badge:
		_storage_badge = Label.new()
		_storage_badge.name = "StorageBadge"
		_storage_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_storage_badge.position = Vector2(-65, -132)
		_storage_badge.custom_minimum_size = Vector2(130, 22)
		_storage_badge.add_theme_color_override("font_color", Color("ffd86b"))
		_storage_badge.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.88))
		_storage_badge.add_theme_constant_override("shadow_offset_x", 1)
		_storage_badge.add_theme_constant_override("shadow_offset_y", 2)
		_storage_badge.add_theme_font_size_override("font_size", 13)
		_storage_badge.z_index = 26
		add_child(_storage_badge)

	_timer_badge = get_node_or_null("TimerBadge") as Label
	if not _timer_badge:
		_timer_badge = Label.new()
		_timer_badge.name = "TimerBadge"
		_timer_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_timer_badge.position = Vector2(-75, -154)
		_timer_badge.custom_minimum_size = Vector2(150, 22)
		_timer_badge.add_theme_color_override("font_color", Color("63f2ff"))
		_timer_badge.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.92))
		_timer_badge.add_theme_constant_override("shadow_offset_x", 1)
		_timer_badge.add_theme_constant_override("shadow_offset_y", 2)
		_timer_badge.add_theme_font_size_override("font_size", 13)
		_timer_badge.z_index = 27
		add_child(_timer_badge)

	_update_overhead_badges()

func _update_overhead_badges() -> void:
	if _storage_badge:
		if is_ghost or stored_gold <= 0 or max_storage <= 0:
			_storage_badge.visible = false
		else:
			_storage_badge.visible = true
			var full_tag: String = " (FULL!)" if stored_gold >= max_storage else ""
			_storage_badge.text = "+%dG%s" % [stored_gold, full_tag]

	if _timer_badge:
		if is_ghost or not is_upgrading:
			_timer_badge.visible = false
		else:
			_timer_badge.visible = true
			_timer_badge.text = "Clear space to finish" if _waiting_for_space else "Upgrading: %s" % format_seconds(upgrade_time_remaining)

static func format_seconds(sec: float) -> String:
	var total: int = maxi(0, int(ceil(sec)))
	@warning_ignore("integer_division")
	var mins: int = total / 60
	var rem: int = total % 60
	return "%02d:%02d" % [mins, rem]

func get_vault_capacity_bonus() -> int:
	if vault_capacity_bonus <= 0:
		return 0
	return vault_capacity_bonus * current_level

func get_income_per_tick() -> int:
	return int(building_data.get("income", 0))

func accumulate_tick_income(style_multiplier: float = 1.0) -> void:
	if is_ghost or max_storage <= 0:
		return
	var base_inc: int = get_income_per_tick()
	if base_inc <= 0 or stored_gold >= max_storage:
		return

	var generated: int = maxi(1, int(round(float(base_inc) * style_multiplier)))
	var was_ready: bool = stored_gold >= max_storage
	stored_gold = mini(max_storage, stored_gold + generated)
	if not was_ready and stored_gold >= max_storage:
		LibraryVFX.world_building(self, 8) # Resource-ready transition, not every tick.
	_update_overhead_badges()
	storage_changed.emit(stored_gold, max_storage)

func collect_stored_gold() -> int:
	if stored_gold <= 0:
		return 0

	# Enforce Storage Vault capacity! If vault is full, collecting from Mines does nothing.
	if GameManager.is_gold_vault_full():
		GameManager.purchase_failed.emit("Gold Vault is FULL (%d / %d)! Build or upgrade a Gold Vault." % [
			GameManager.current_gold, GameManager.max_gold_capacity
		])
		return 0

	var added: int = GameManager.add_gold(stored_gold, true)
	if added <= 0:
		return 0

	stored_gold = maxi(0, stored_gold - added)
	# Wear is incurred only on a successful collection from a placed mine.
	if not is_ghost and building_name.to_lower().replace(" ", "") == "goldmine":
		maintenance_condition = maxi(0, maintenance_condition - 1)
	_update_overhead_badges()
	storage_changed.emit(stored_gold, max_storage)
	gold_collected.emit(added)
	if AudioManager:
		AudioManager.play_sfx("gold_collect")
	_play_collect_pop_effect(added)
	if building_name.to_lower().replace(" ", "") == "goldmine":
		LibraryVFX.world_building(self, 4)
	# Gold is a shared pool, not individual vault balances. Use the nearest
	# placed Gold Vault as a single visual representative after a positive
	# collection; no vault is chosen if there isn't a live placed one.
	var nearest: Building = null
	var best_distance: float = INF
	for vault: Building in GameManager.placed_buildings:
		if not is_instance_valid(vault) or vault.is_ghost or not vault.is_inside_tree():
			continue
		if vault.building_name.to_lower().replace(" ", "") != "goldvault":
			continue
		var distance: float = global_position.distance_squared_to(vault.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest = vault
	if is_instance_valid(nearest):
		LibraryVFX.world_building(nearest, 5)
	return added

# Free, optional maintenance. Persist condition before presenting success;
# repair is unavailable for previews, during upgrades or while saves are blocked.
func repair_maintenance() -> bool:
	if is_ghost or not is_inside_tree() or is_upgrading or maintenance_condition >= 100:
		return false
	if building_name.to_lower().replace(" ", "") != "goldmine" or not GameManager or not SaveManager:
		return false
	if not GameManager.placed_buildings.has(self):
		return false
	var before: int = maintenance_condition
	maintenance_condition = 100
	if not SaveManager.save_game():
		maintenance_condition = before
		GameManager.sync_placed_buildings_snapshot()
		GameManager.purchase_failed.emit("Could not save maintenance; the mine was not repaired.")
		return false
	preload("res://Scripts/UI/VFXFutureEvents.gd").building_repaired(self)
	if not SaveManager._last_primary_write_ok:
		GameManager.purchase_failed.emit("Maintenance was saved to the backup; the primary save needs attention.")
	return true

# Presentation only: preserve the building's own scale on repeated taps.
func play_selection_pop() -> void:
	# Show the town signal on inspecting the actual Town Hall; an actual full
	# vault gets its own cue only when the player selects a Gold Vault.
	var key: String = building_name.to_lower().replace(" ", "")
	if not is_ghost and key == "townhall":
		LibraryVFX.world_building(self, 3)
	elif not is_ghost and key == "goldvault" and GameManager and GameManager.is_gold_vault_full():
		LibraryVFX.world_building(self, 6)
	if _selection_tween and _selection_tween.is_valid():
		_selection_tween.kill()
		scale = _selection_base_scale
	_selection_base_scale = scale
	_selection_tween = create_tween()
	_selection_tween.tween_property(self, "scale", _selection_base_scale * 1.09, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_selection_tween.tween_property(self, "scale", _selection_base_scale, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _play_collect_pop_effect(amount: int) -> void:
	if sprite:
		var base_scale: Vector2 = sprite.scale
		var tw: Tween = create_tween()
		tw.tween_property(sprite, "scale", base_scale * 1.12, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite, "scale", base_scale, 0.14)

	var float_lbl := Label.new()
	float_lbl.text = "+%d Gold!" % amount
	float_lbl.position = Vector2(-45, -110)
	float_lbl.z_index = 150
	float_lbl.add_theme_color_override("font_color", Color("ffe066"))
	float_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	float_lbl.add_theme_font_size_override("font_size", 16)
	add_child(float_lbl)

	var f_tw: Tween = create_tween()
	f_tw.set_parallel(true)
	f_tw.tween_property(float_lbl, "position:y", float_lbl.position.y - 48.0, 0.75)
	f_tw.tween_property(float_lbl, "modulate:a", 0.0, 0.75)
	f_tw.chain().tween_callback(float_lbl.queue_free)

func is_dna_splicer() -> bool:
	return building_name.to_lower().replace(" ", "") == "dnasplicer"

# --- ROTATION ('R' KEY) ---

func rotate_90() -> void:
	rotation_steps = (rotation_steps + 1) % 4
	grid_size = Vector2i(grid_size.y, grid_size.x)
	_apply_rotation_visuals()
	_update_ground_shadow()

func _apply_rotation_visuals() -> void:
	if not sprite:
		sprite = get_node_or_null("Sprite2D") as Sprite2D
	if sprite:
		# Mirror isometric sprite cleanly on odd 90-degree rotations
		sprite.flip_h = (rotation_steps % 2 == 1)

func set_grid_position(grid_pos: Vector2i, world_pos: Vector2) -> void:
	grid_position = grid_pos
	position = world_pos

func set_ghost_mode(ghost_active: bool, is_valid: bool = true) -> void:
	is_ghost = ghost_active
	if is_ghost:
		modulate = Color(0.4, 1.0, 0.4, 0.65) if is_valid else Color(1.0, 0.3, 0.3, 0.65)
		z_index = 100
	else:
		refresh_faction_tint()
		z_index = grid_position.x + grid_position.y + grid_size.x + grid_size.y
	_update_overhead_badges()
	_update_ground_shadow()

# Town Halls, Gold Mines and Gold Vaults grow on the grid. Existing saved footprints are
# never reduced, so older bases retain their positions and occupied cells.
func grows_with_level() -> bool:
	var key := building_name.to_lower().replace(" ", "")
	return key == "townhall" or key == "goldmine" or key == "goldvault"

func footprint_for_level(level: int) -> Vector2i:
	if not grows_with_level():
		return grid_size
	var key := building_name.to_lower().replace(" ", "")
	var sizes: Array = GROWING_FOOTPRINTS[key]
	var side: int = int(sizes[clampi(level - 1, 0, sizes.size() - 1)]) * _fine_footprint_factor
	return Vector2i(maxi(grid_size.x, side), maxi(grid_size.y, side))

func _building_manager() -> Variant:
	var container := get_parent()
	if not container or not container.get_parent():
		return null
	return container.get_parent().get_node_or_null("BuildingManager")

func _space_for_next_level() -> bool:
	if not grows_with_level():
		return true
	var manager: Variant = _building_manager()
	return manager != null and manager.can_expand_building(self, footprint_for_level(current_level + 1))

func _apply_footprint_scale() -> void:
	if not sprite or not grows_with_level():
		return
	# The existing Town Hall art was sized for 4x4; mine art for 2x2.
	var reference: float = 4.0 if is_town_hall() else 2.0
	sprite.scale = _base_sprite_scale * (float(maxi(grid_size.x, grid_size.y)) / (reference * float(_fine_footprint_factor)))

# --- TIMED UPGRADES & GEM RUSH ---

func is_max_level() -> bool:
	return current_level >= max_level

func get_upgrade_duration_seconds() -> float:
	# Lv1 -> Lv2 = 60s (1 min); Lv2 -> Lv3 = 300s (5 mins)
	if current_level == 1:
		return 60.0
	return 300.0

func get_rush_gem_cost() -> int:
	if not is_upgrading or upgrade_time_remaining <= 0.0:
		return 0
	return maxi(1, int(ceil(upgrade_time_remaining / 30.0)))

func start_timed_upgrade() -> bool:
	if current_level >= max_level or is_upgrading or is_decoration:
		return false

	# Clash of Clans Progression Rule: Non-Town-Hall buildings cannot upgrade past the current Town Hall Level!
	if not is_town_hall() and GameManager.has_placed_town_hall():
		var th_lv: int = GameManager.get_town_hall_level()
		if current_level >= th_lv:
			GameManager.purchase_failed.emit("Upgrade Town Hall to Lv.%d first to unlock Lv.%d upgrades!" % [current_level + 1, current_level + 1])
			return false

	if not _space_for_next_level():
		GameManager.purchase_failed.emit("Clear space around this building before upgrading.")
		return false

	if GameManager.get_builders_available() <= 0:
		GameManager.purchase_failed.emit("All Builders are busy! Wait or buy another Builder Hut.")
		return false

	if not GameManager.spend_gold(upgrade_cost):
		return false

	is_upgrading = true
	upgrade_time_remaining = get_upgrade_duration_seconds()
	_update_overhead_badges()
	GameManager.notify_builder_state_changed()
	upgrade_started.emit(self, upgrade_time_remaining)
	LibraryVFX.world_building(self, 9) # Builder dispatch on successful start.
	if AudioManager:
		AudioManager.play_building_place()
	if SaveManager:
		SaveManager.save_game()
	return true

func rush_upgrade_with_gems() -> bool:
	if not is_upgrading:
		return false
	if not _space_for_next_level():
		GameManager.purchase_failed.emit("Clear space around this building before finishing the upgrade.")
		return false
	var gem_cost: int = get_rush_gem_cost()
	if not GameManager.spend_gems(gem_cost):
		return false
	_complete_upgrade()
	return true

func _complete_upgrade() -> void:
	upgrade_time_remaining = 0.0
	if not _space_for_next_level():
		if not _waiting_for_space:
			_waiting_for_space = true
			GameManager.purchase_failed.emit("Clear space around this building to finish its upgrade.")
			_update_overhead_badges()
		return
	_waiting_for_space = false
	if not upgrade_building():
		return
	is_upgrading = false
	_update_overhead_badges()
	GameManager.notify_builder_state_changed()
	if SaveManager:
		SaveManager.save_game()

func upgrade_building() -> bool:
	if current_level >= max_level:
		return false
	if grows_with_level():
		var manager: Variant = _building_manager()
		if not manager or not manager.expand_building(self, footprint_for_level(current_level + 1)):
			return false

	current_level += 1

	var current_income: int = get_income_per_tick()
	if current_income > 0:
		building_data["income"] = current_income * 2
	if max_storage > 0:
		max_storage = int(round(float(max_storage) * 1.75))
	upgrade_cost = int(round(float(upgrade_cost) * 1.6))

	_apply_level_visuals()
	refresh_faction_tint()
	_update_overhead_badges()
	if get_parent():
		LevelUpVFXScript.spawn_world_burst(get_parent(), position)
	storage_changed.emit(stored_gold, max_storage)
	upgraded.emit(self, current_level)
	if not is_ghost:
		LibraryVFX.world_building(self, 1)
	return true

func _apply_level_visuals() -> void:
	if not sprite:
		sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		return

	var tex_index: int = current_level - 1
	if tex_index >= 0 and tex_index < level_textures.size() and level_textures[tex_index] != null:
		sprite.texture = level_textures[tex_index]

	_apply_rotation_visuals()
	_apply_footprint_scale()
	_recalculate_sprite_offset()
	_update_ground_shadow()

func _recalculate_sprite_offset() -> void:
	if not sprite or not sprite.texture:
		return

	# The reviewed growing buildings include uneven transparent margins. Align
	# occupied pixels, not the empty canvas, to the existing footprint anchor.
	# This is visual only: no grid coordinates, footprints or saves are changed.
	if _on_floating_islands() and grows_with_level() and sprite.centered:
		var image: Image = sprite.texture.get_image()
		if image:
			var bounds: Rect2i = image.get_used_rect()
			if bounds.size.x > 0 and bounds.size.y > 0:
				var center: Vector2 = sprite.texture.get_size() * 0.5
				sprite.offset = Vector2(center.x - (float(bounds.position.x) + float(bounds.size.x) * 0.5), center.y - float(bounds.end.y))
				return
	if sprite.centered:
		sprite.offset.y = -sprite.texture.get_height() * 0.5
	else:
		sprite.offset.y = -sprite.texture.get_height()

# --- SAVE / RESTORE SERIALIZATION ---

func serialize_building() -> Dictionary:
	var data: Dictionary = {
		"scene_path": scene_path_override if scene_path_override != "" else ("res://Scenes/Buildings/%s.tscn" % building_name),
		"building_name": building_name,
		"grid_x": grid_position.x,
		"grid_y": grid_position.y,
		"size_x": grid_size.x,
		"size_y": grid_size.y,
		"rotation_steps": rotation_steps,
		"current_level": current_level,
		"stored_gold": stored_gold,
		"max_storage": max_storage,
		"income": get_income_per_tick(),
		"upgrade_cost": upgrade_cost,
		"is_upgrading": is_upgrading,
		"upgrade_time_remaining": upgrade_time_remaining,
		"maintenance_condition": maintenance_condition
	}
	if _fine_footprint_factor > 1:
		data["fine_footprint_factor"] = _fine_footprint_factor
	return data

func apply_saved_state(state: Dictionary) -> void:
	_fine_footprint_factor = 2 if GameManager and GameManager.world_layout == "floating_islands_v2" and int(state.get("fine_footprint_factor", 1)) == 2 else 1
	rotation_steps = int(state.get("rotation_steps", 0))
	grid_size = Vector2i(int(state.get("size_x", grid_size.x)), int(state.get("size_y", grid_size.y)))
	current_level = clampi(int(state.get("current_level", 1)), 1, max_level)
	stored_gold = maxi(0, int(state.get("stored_gold", 0)))
	var condition_value: Variant = state.get("maintenance_condition", 100)
	maintenance_condition = clampi(int(condition_value), 0, 100) if (condition_value is int or condition_value is float) and is_finite(float(condition_value)) else 100
	max_storage = maxi(0, int(state.get("max_storage", max_storage)))
	building_data["income"] = int(state.get("income", get_income_per_tick()))
	upgrade_cost = maxi(0, int(state.get("upgrade_cost", upgrade_cost)))
	is_upgrading = bool(state.get("is_upgrading", false))
	upgrade_time_remaining = maxf(0.0, float(state.get("upgrade_time_remaining", 0.0)))
	# Even a completed timer waits for the manager to restore all occupied cells
	# before _process attempts expansion; no overwrite of another saved building.
	_apply_level_visuals()
	_update_overhead_badges()
