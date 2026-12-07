extends Node

const SAVE_PATH: String = "user://savegame.json"

signal game_saved()
signal game_loaded()

var loaded_save_data: Dictionary = {}
var has_loaded_save: bool = false
var _autosave_timer: Timer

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
	if not GameManager:
		return false

	# Ensure live WorldMap buildings/obstacles snapshot is captured if currently on the base scene
	GameManager.sync_placed_buildings_snapshot()

	var payload: Dictionary = {
		"version": 2,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"current_gold": GameManager.current_gold,
		"premium_gems": GameManager.premium_gems,
		"arena_wins": GameManager.arena_wins,
		"builders_total": GameManager.builders_total,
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

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		push_warning("SaveManager: Could not write to " + SAVE_PATH)
		return false

	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	game_saved.emit()
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		has_loaded_save = false
		return false

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return false

	var text: String = file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		push_warning("SaveManager: Corrupted save file at " + SAVE_PATH)
		return false

	loaded_save_data = json.data
	has_loaded_save = true

	if AchievementManager and loaded_save_data.has("achievements") and loaded_save_data["achievements"] is Dictionary:
		AchievementManager.deserialize_state(loaded_save_data["achievements"])

	if GameManager and GameManager.has_method("apply_loaded_save_data"):
		GameManager.apply_loaded_save_data(loaded_save_data)

	game_loaded.emit()
	return true
