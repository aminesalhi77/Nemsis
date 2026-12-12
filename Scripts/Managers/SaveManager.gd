extends Node

const SAVE_PATH: String = "user://savegame.json"
const BACKUP_SAVE_PATH: String = "user://savegame_backup.json"
const IslandBackupRecords = preload("res://Scripts/World/IslandBackupRecords.gd")

signal game_saved()
signal game_loaded()

var loaded_save_data: Dictionary = {}
var has_loaded_save: bool = false
var _autosave_timer: Timer
var _last_primary_write_ok: bool = false
var _island_transition_in_progress: bool = false
# Set only after a verified v2 candidate is committed and while its scene loads.
var _fine_grid_reload_pending: bool = false
# Short stage code only; never include save contents or player paths.
var island_backup_failure_stage: String = ""

func _ready() -> void:
	load_game()

	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = 20.0
	_autosave_timer.autostart = true
	_autosave_timer.one_shot = false
	_autosave_timer.timeout.connect(save_game)
	add_child(_autosave_timer)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()

func save_game() -> bool:
	_last_primary_write_ok = false
	if _island_transition_in_progress:
		return false
	if not GameManager:
		return false
	# A moved building is temporarily marked as a ghost and omitted by the
	# normal snapshotter. Never replace a save with that partial snapshot.
	for building: Building in GameManager.placed_buildings:
		if is_instance_valid(building) and building.is_ghost:
			var manager: Variant = building._building_manager()
			if manager and manager.is_moving:
				return false

	# Ensure live WorldMap buildings/obstacles snapshot is captured if currently on the base scene
	GameManager.sync_placed_buildings_snapshot()

	var payload: Dictionary = {
		"version": 3,
		"world_layout": GameManager.world_layout,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"selected_faction": GameManager.selected_faction,
		"current_gold": GameManager.current_gold,
		"premium_gems": GameManager.premium_gems,
		"arena_wins": GameManager.arena_wins,
		"builders_total": GameManager.builders_total,
		"inventory": GameManager.inventory.duplicate(true),
		"daily_deal_state": GameManager.daily_deal_state.duplicate(true),
		"mailbox_messages": GameManager.mailbox_messages.duplicate(true),
		"owned_mutants": GameManager.owned_mutants.duplicate(true),
		"hybrid_counter": GameManager._hybrid_counter,
		"instance_counter": GameManager._mutant_instance_counter,
		"buildings_placed": GameManager.saved_buildings_snapshot.duplicate(true),
		"obstacles_placed": GameManager.saved_obstacles_snapshot.duplicate(true),
		"quest_index": GameManager._quest_index,
		"current_quest": GameManager.current_quest.duplicate(true),
		"daily_login": GameManager.daily_login_state.duplicate(true),
		"achievements": AchievementManager.serialize_state() if AchievementManager else {}
	}

	var serialized: String = JSON.stringify(payload, "\t")
	var wrote_primary: bool = _write_json_string(SAVE_PATH, serialized)
	_last_primary_write_ok = wrote_primary
	var wrote_backup: bool = _write_json_string(BACKUP_SAVE_PATH, serialized)

	if not wrote_primary and not wrote_backup:
		push_warning("SaveManager: Failed writing both primary and backup save files!")
		return false

	game_saved.emit()
	return true

## Capture a separate, verified pre-migration snapshot. The normal rotating
## backup is overwritten by autosave, so it is not sufficient for migration.
## The normal save can be written even if this backup later fails.
## Returns an empty string on failure; no world layout is changed here.
func create_island_migration_backup(expected_layout: String = "grounded") -> String:
	island_backup_failure_stage = ""
	if expected_layout not in ["grounded", "floating_islands_v1"]:
		return _island_backup_failed("unsupported_backup_layout")
	if not GameManager or GameManager.world_layout != expected_layout:
		return _island_backup_failed("unexpected_layout")
	if not save_game() or not _last_primary_write_ok:
		return _island_backup_failed("primary_save")
	var source := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not source:
		return _island_backup_failed("primary_read")
	var text: String = source.get_as_text()
	source.close()
	if text.strip_edges().is_empty():
		return _island_backup_failed("primary_empty")
	var parsed := JSON.new()
	if parsed.parse(text) != OK or not parsed.data is Dictionary:
		return _island_backup_failed("primary_invalid_json")
	var saved: Dictionary = parsed.data
	if str(saved.get("world_layout", "grounded")) != expected_layout:
		return _island_backup_failed("unexpected_layout")
	if not IslandBackupRecords.matches_serialized_records(saved.get("buildings_placed"), GameManager.saved_buildings_snapshot):
		return _island_backup_failed("building_snapshot_mismatch")
	var prefix: String = "savegame_before_islands" if expected_layout == "grounded" else "savegame_before_fine_grid"
	var backup_path := "user://%s_%d_%d.json" % [prefix, int(Time.get_unix_time_from_system()), Time.get_ticks_msec()]
	if FileAccess.file_exists(backup_path):
		return _island_backup_failed("backup_name_exists")
	if not _write_json_string(backup_path, text):
		return _island_backup_failed("backup_write")
	var verify := FileAccess.open(backup_path, FileAccess.READ)
	if not verify:
		return _island_backup_failed("backup_read")
	var copy: String = verify.get_as_text()
	verify.close()
	if copy != text:
		return _island_backup_failed("backup_mismatch")
	return backup_path

func _island_backup_failed(stage: String) -> String:
	island_backup_failure_stage = stage
	return ""

func _write_json_string(path: String, content: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		push_warning("SaveManager: Could not write to " + path)
		return false
	file.store_string(content)
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		push_warning("SaveManager: Error writing " + path)
		return false
	return true

func _try_read_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var text: String = file.get_as_text()
	file.close()
	if text.strip_edges() == "":
		return {}
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("SaveManager: Corrupted or unreadable save file at " + path)
		return {}
	return json.data as Dictionary

func load_game() -> bool:
	var data: Dictionary = _try_read_dictionary(SAVE_PATH)
	if data.is_empty():
		# Automatically fall back to savegame_backup.json if primary save is missing or corrupted
		data = _try_read_dictionary(BACKUP_SAVE_PATH)
		if not data.is_empty():
			push_warning("SaveManager: Primary save failed; automatically restored from " + BACKUP_SAVE_PATH)

	if data.is_empty():
		has_loaded_save = false
		return false

	loaded_save_data = data
	has_loaded_save = true

	if AchievementManager and loaded_save_data.has("achievements") and loaded_save_data["achievements"] is Dictionary:
		AchievementManager.deserialize_state(loaded_save_data["achievements"])

	if GameManager and GameManager.has_method("apply_loaded_save_data"):
		GameManager.apply_loaded_save_data(loaded_save_data)

	game_loaded.emit()
	return true
