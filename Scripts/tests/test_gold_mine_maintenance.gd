extends SceneTree
## Optional, no-save smoke checks for legacy condition and storage validation.
const StorageRules = preload("res://Scripts/World/BuildingStorageRules.gd")

func _initialize() -> void:
	var mine := Building.new()
	mine.building_name = "GoldMine"
	mine.scene_path_override = "res://Scenes/Buildings/GoldMine.tscn"
	mine.apply_saved_state({})
	assert(mine.maintenance_condition == 100)
	mine.apply_saved_state({"maintenance_condition": 42})
	assert(mine.maintenance_condition == 42)
	var record: Dictionary = mine.serialize_building()
	assert(record.maintenance_condition == 42)
	assert(StorageRules.check(record, false, false).ok)
	record.erase("maintenance_condition")
	assert(StorageRules.check(record, false, false).ok)
	record.maintenance_condition = -1
	assert(not StorageRules.check(record, false, false).ok)
	record.maintenance_condition = 101
	assert(not StorageRules.check(record, false, false).ok)
	# An unplaced building cannot commit repair or touch a save.
	assert(not mine.repair_maintenance())
	mine.free()
	print("Gold Mine maintenance offline checks passed")
	quit(0)
