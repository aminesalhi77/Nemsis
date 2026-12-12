extends SceneTree
## Manual Godot test: unique disposable fixture files only, never player saves.
## Back up the user-data directory before any project test because autoloads may run.
const Transaction = preload("res://Scripts/World/IslandFineGridTransaction.gd")
const Review = preload("res://Scripts/World/IslandFineGridReview.gd")
const Layout = preload("res://Scripts/World/FloatingIslandLayout.gd")
class FakeWriter extends RefCounted:
	var _island_transition_in_progress := true
	var fail_write := false
	func _write_json_string(path: String, content: String) -> bool:
		if fail_write:
			return false
		var f := FileAccess.open(path, FileAccess.WRITE)
		if not f:
			return false
		f.store_string(content)
		f.flush()
		var err := f.get_error()
		f.close()
		return err == OK

var failures := 0
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func _initialize() -> void:
	var token := "t%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	var base := "user://fine_grid_safety_test_" + token
	var primary := base + "_primary.json"
	var backup := base + "_backup.json"
	var temporary := backup + ".candidate.tmp"
	if FileAccess.file_exists(primary) or FileAccess.file_exists(backup) or FileAccess.file_exists(temporary):
		push_error("Fixture name already exists; no files touched")
		quit(1)
		return
	var writer := FakeWriter.new()
	var records: Array = [{"scene_path": "res://Scenes/Buildings/TownHall.tscn", "building_name": "TownHall", "grid_x": 1, "grid_y": 1, "size_x": 2, "size_y": 2, "current_level": 1}]
	var review: Dictionary = Review.create(records, Layout.grids())
	if not review.get("ok", false):
		push_error("Cannot create synthetic reviewed records")
		quit(1)
		return
	var converted: Array = review["converted"]
	var text := JSON.stringify({"world_layout": "floating_islands_v1", "buildings_placed": records, "inventory": {"test": 123}}, "\t")
	if not writer._write_json_string(primary, text):
		push_error("Cannot write disposable primary")
		quit(1)
		return
	if not writer._write_json_string(backup, text):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(primary))
		push_error("Cannot write disposable backup")
		quit(1)
		return
	writer._island_transition_in_progress = false
	check(Transaction.commit_test_fixture(writer, records, records, converted, token)["stage"] == "save_not_paused", "unpaused save rejected")
	writer._island_transition_in_progress = true
	var changed: Array = records.duplicate(true)
	changed[0]["grid_x"] = 3
	check(Transaction.commit_test_fixture(writer, changed, records, converted, token)["stage"] == "stale_base", "stale records rejected")
	writer.fail_write = true
	check(Transaction.commit_test_fixture(writer, records, records, converted, token)["stage"] == "temp_write", "temporary write failure rejected")
	writer.fail_write = false
	check(FileAccess.get_file_as_string(primary) == text and FileAccess.get_file_as_string(backup) == text, "failures leave both fixtures untouched")
	var result: Dictionary = Transaction.commit_test_fixture(writer, records, records, converted, token)
	check(FileAccess.get_file_as_string(backup) == text, "backup fixture remains intact")
	if result.get("ok", false):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(primary))
		check(parsed is Dictionary and parsed.get("world_layout") == "floating_islands_v2", "successful fixture is v2")
		if parsed is Dictionary:
			check(parsed.get("inventory", {}).get("test") == 123, "other data preserved")
	elif result.get("stage") == "primary_replace":
		# Replacing an existing destination may not be supported on this platform.
		check(FileAccess.get_file_as_string(primary) == text, "failed replacement leaves fixture intact")
	else:
		check(false, "unexpected transaction failure: " + str(result.get("stage")))
	for path: String in [primary, backup, temporary]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failures else 0)
