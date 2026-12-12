extends RefCounted
## Candidate transaction for an explicitly approved v1 -> v2 migration.
## Used only by the disabled-by-default experimental conversion flow.
## The caller must pause autosaves before entering
## and keep them paused after any failure until the backup is inspected.
const Review = preload("res://Scripts/World/IslandFineGridReview.gd")
const Layout = preload("res://Scripts/World/FloatingIslandLayout.gd")
const BackupRecords = preload("res://Scripts/World/IslandBackupRecords.gd")
const PRIMARY_PATH := "user://savegame.json"

static func _failure(stage: String, replaced: bool = false) -> Dictionary:
	return {"ok": false, "stage": stage, "primary_replaced": replaced}

static func _read_text(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		return {"ok": false}
	var content: String = f.get_as_text()
	f.close()
	return {"ok": true, "text": content}

## Does not mutate live nodes or GameManager. It verifies the current primary
## matches the separately verified backup before preparing a replacement. A
## failed rename leaves the primary alone on supported platforms; a successful
## rename followed by read failure reports primary_replaced so the caller can
## keep saving paused and direct the user to the separate backup.
static func commit(save_manager: Variant, layout: String, live_records: Array, reviewed_records: Array, converted: Array, backup_path: String) -> Dictionary:
	return _commit_at(save_manager, layout, live_records, reviewed_records, converted, backup_path, PRIMARY_PATH, "user://savegame_before_fine_grid_")

## Isolated fixture path namespace only. Never points at the player's save.
## The test creates the fixture files and refuses to overwrite existing names.
static func commit_test_fixture(save_manager: Variant, live_records: Array, reviewed_records: Array, converted: Array, token: String) -> Dictionary:
	if not token.is_valid_identifier():
		return _failure("invalid_fixture_token")
	var base := "user://fine_grid_safety_test_" + token
	return _commit_at(save_manager, "floating_islands_v1", live_records, reviewed_records, converted, base + "_backup.json", base + "_primary.json", base + "_backup")

static func _commit_at(save_manager: Variant, layout: String, live_records: Array, reviewed_records: Array, converted: Array, backup_path: String, primary_path: String, prefix: String) -> Dictionary:
	if not save_manager or not save_manager._island_transition_in_progress:
		return _failure("save_not_paused")
	if layout != "floating_islands_v1" or live_records != reviewed_records:
		return _failure("stale_base")
	if not backup_path.begins_with(prefix) or not backup_path.ends_with(".json") or backup_path.trim_prefix(prefix).contains("/") or backup_path.contains("\\"):
		return _failure("invalid_backup_path")
	var review: Dictionary = Review.create(reviewed_records, Layout.grids())
	if not review.get("ok", false) or review["converted"] != converted:
		return _failure("invalid_conversion")
	var backup: Dictionary = _read_text(backup_path)
	var primary: Dictionary = _read_text(primary_path)
	if not backup.get("ok", false) or not primary.get("ok", false):
		return _failure("source_read")
	var text: String = backup["text"]
	if text.is_empty() or primary["text"] != text:
		return _failure("primary_changed")
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return _failure("invalid_backup")
	var payload: Dictionary = parser.data
	if str(payload.get("world_layout", "grounded")) != layout or not BackupRecords.matches_serialized_records(payload.get("buildings_placed"), reviewed_records):
		return _failure("backup_mismatch")
	payload["world_layout"] = "floating_islands_v2"
	payload["buildings_placed"] = converted.duplicate(true)
	var candidate: String = JSON.stringify(payload, "\t")
	var temp_path: String = backup_path + ".candidate.tmp"
	if FileAccess.file_exists(temp_path):
		return _failure("temp_exists")
	if not save_manager._write_json_string(temp_path, candidate):
		return _failure("temp_write")
	var temp: Dictionary = _read_text(temp_path)
	if not temp.get("ok", false) or temp["text"] != candidate:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		return _failure("temp_verify")
	# Check again immediately before replacement. This is not a file lock;
	# never run migration alongside another process using the same save.
	var latest: Dictionary = _read_text(primary_path)
	if not latest.get("ok", false) or latest["text"] != text:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		return _failure("primary_changed")
	# Same user directory avoids cross-filesystem moves. Some platforms may
	# refuse replacement of an existing file; fail closed if rename is rejected.
	var err: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), ProjectSettings.globalize_path(primary_path))
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
		return _failure("primary_replace")
	var after: Dictionary = _read_text(primary_path)
	if not after.get("ok", false) or after["text"] != candidate:
		return _failure("primary_verify", true)
	return {"ok": true, "stage": "", "primary_replaced": true}
