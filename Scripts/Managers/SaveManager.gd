extends Node

const SAVE_PATH: String = "user://savegame.json"
const BACKUP_SAVE_PATH: String = "user://savegame_backup.json"
const IslandBackupRecords = preload("res://Scripts/World/IslandBackupRecords.gd")
const SaveRecoveryRules = preload("res://Scripts/World/SaveRecoveryRules.gd")

signal game_saved()
signal game_loaded()

var loaded_save_data: Dictionary = {}
var has_loaded_save: bool = false
var _autosave_timer: Timer
var _last_primary_write_ok: bool = false
var _save_revision: int = 0
# Never let autosave replace unreadable existing copies with a fresh starter game.
var _save_recovery_blocked: bool = false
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
	if _save_recovery_blocked:
		push_warning("SaveManager: saves are blocked until unreadable save files are recovered")
		return false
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

	if _save_revision >= SaveRecoveryRules.MAX_REVISION:
		push_warning("SaveManager: save revision limit reached")
		return false
	var next_revision: int = _save_revision + 1
	var payload: Dictionary = {
		"version": 3,
		"save_revision": next_revision,
		"world_layout": GameManager.world_layout,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"selected_faction": GameManager.selected_faction,
		"current_gold": GameManager.current_gold,
		"premium_gems": GameManager.premium_gems,
		"arena_wins": GameManager.arena_wins,
		"arena_i_highest_cleared": GameManager.arena_i_highest_cleared,
		"builders_total": GameManager.builders_total,
		"inventory": GameManager.inventory.duplicate(true),
		"stored_buildings": GameManager.stored_buildings,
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
	# Godot's Windows rename may delete an existing destination before moving
	# the temporary file. Preserve the newest valid copy until the other path
	# has succeeded; never risk both copies when the first replacement fails.
	var disk_primary: Dictionary = _try_read_dictionary(SAVE_PATH)
	var disk_backup: Dictionary = _try_read_dictionary(BACKUP_SAVE_PATH)
	var retained: String = SaveRecoveryRules.choose(disk_primary, disk_backup)
	if retained.is_empty():
		if _save_revision != 0 or FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_SAVE_PATH):
			push_warning("SaveManager: no current valid copy; refusing to overwrite existing saves")
			return false
	else:
		var newest: Dictionary = disk_primary if retained == "primary" else disk_backup
		if SaveRecoveryRules.revision(newest) != _save_revision:
			push_warning("SaveManager: save files changed externally; refusing to overwrite them")
			return false
	var first_path: String = BACKUP_SAVE_PATH if retained == "primary" else SAVE_PATH
	var second_path: String = SAVE_PATH if first_path == BACKUP_SAVE_PATH else BACKUP_SAVE_PATH
	if not _write_save_copy(first_path, serialized):
		push_warning("SaveManager: staged save failed; retained copy was not touched")
		return false
	# A new valid copy exists. A mirror failure is nonfatal: recovery chooses
	# the newer revision and the new copy remains untouched.
	var mirror_written: bool = _write_save_copy(second_path, serialized)
	_last_primary_write_ok = first_path == SAVE_PATH or (second_path == SAVE_PATH and mirror_written)
	if not mirror_written:
		push_warning("SaveManager: save committed to one copy; mirror write failed")

	_save_revision = next_revision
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

## Write and close a sibling temporary file before replacing the destination.
## The temp never becomes a load candidate. Rename failure leaves the previous
## copy intact until replacement is attempted; rename may delete the destination
## before failing on Windows. Callers must retain another verified copy first.
## Exact crash/flush guarantees depend on the filesystem.
func _write_save_copy(path: String, content: String) -> bool:
	var temp_path: String = path + ".tmp"
	if not _write_json_string(temp_path, content):
		return false
	var verify := FileAccess.open(temp_path, FileAccess.READ)
	if not verify:
		return false
	var written: String = verify.get_as_text()
	verify.close()
	if written != content:
		push_warning("SaveManager: temporary save verification failed")
		return false
	var error: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(path))
	if error != OK:
		push_warning("SaveManager: could not replace save copy (error %d)" % error)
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
	var primary: Dictionary = _try_read_dictionary(SAVE_PATH)
	var backup: Dictionary = _try_read_dictionary(BACKUP_SAVE_PATH)
	var chosen: String = SaveRecoveryRules.choose(primary, backup)
	if chosen.is_empty():
		has_loaded_save = false
		_save_recovery_blocked = FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_SAVE_PATH) or FileAccess.file_exists(SAVE_PATH + ".tmp") or FileAccess.file_exists(BACKUP_SAVE_PATH + ".tmp")
		if _save_recovery_blocked:
			push_error("SaveManager: no valid save copy; automatic saving is disabled to protect existing files")
		return false
	_save_recovery_blocked = false
	var data: Dictionary = backup if chosen == "backup" else primary
	if chosen == "backup":
		push_warning("SaveManager: using newer or recovered backup save")
	_save_revision = SaveRecoveryRules.revision(data)

	loaded_save_data = data
	has_loaded_save = true

	if AchievementManager and loaded_save_data.has("achievements") and loaded_save_data["achievements"] is Dictionary:
		AchievementManager.deserialize_state(loaded_save_data["achievements"])

	if GameManager and GameManager.has_method("apply_loaded_save_data"):
		GameManager.apply_loaded_save_data(loaded_save_data)

	game_loaded.emit()
	return true
