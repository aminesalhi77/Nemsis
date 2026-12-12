extends SceneTree
## Synthetic in-memory diagnostic only: never reads or writes a player save.
## Reports whether the same JSON roundtrip comparison used by backup verification
## preserves representative records on this Godot version; it does not explain
## every possible migration failure or exercise file I/O.
func _initialize() -> void:
	var records: Array = [{
		"building_name": "DiagnosticHall", "grid_x": 3, "grid_y": -2,
		"current_level": 2, "stored_gold": 17, "is_upgrading": true,
		"upgrade_time_remaining": 14.123456789012345
	}]
	var encoded: String = JSON.stringify({"buildings_placed": records}, "\t")
	var json := JSON.new()
	if json.parse(encoded) != OK or not json.data is Dictionary:
		printerr("FAIL: synthetic JSON could not be parsed")
		quit(1)
		return
	var decoded: Dictionary = json.data
	var same: bool = decoded.get("buildings_placed", []) == records
	print("Synthetic backup comparison equal: ", same)
	if not same:
		print("The exact equality guard can reject this JSON roundtrip; this is only a possible cause, not proof of the user's failure.")
	else:
		print("This sample did not reproduce a mismatch; file and live-state failures remain possible.")
	quit(0)
