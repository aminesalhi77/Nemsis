extends SceneTree
## Synthetic in-memory tests only. No file or player save operations.
const BackupRecords = preload("res://Scripts/World/IslandBackupRecords.gd")
var failures: int = 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func _initialize() -> void:
	var records: Array = [{
		"building_name": "DiagnosticHall", "grid_x": 3, "grid_y": -2,
		"current_level": 2, "stored_gold": 17, "is_upgrading": true,
		"upgrade_time_remaining": 14.123456789012345
	}]
	var json := JSON.new()
	check(json.parse(JSON.stringify({"buildings_placed": records}, "\t")) == OK, "sample should parse")
	if not json.data is Dictionary:
		quit(1)
		return
	var saved: Array = json.data["buildings_placed"]
	check(BackupRecords.matches_serialized_records(saved, records), "saved JSON representation matches original")
	var changed: Array = saved.duplicate(true)
	changed[0]["grid_x"] = 400
	check(not BackupRecords.matches_serialized_records(changed, records), "changed position must fail")
	changed = saved.duplicate(true)
	changed[0]["stored_gold"] = 999
	check(not BackupRecords.matches_serialized_records(changed, records), "changed resource must fail")
	check(not BackupRecords.matches_serialized_records(null, records), "missing records must fail")
	check(not BackupRecords.matches_serialized_records({}, records), "wrong record type must fail")
	check(BackupRecords.matches_serialized_records([], []), "empty base can match")
	quit(1 if failures else 0)
