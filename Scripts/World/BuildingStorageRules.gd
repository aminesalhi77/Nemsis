extends RefCounted
## Conservative, side-effect-free preflight for future inventory transfers.
## A success here does NOT mutate the world or persist anything. Callers must
## recheck immediately before committing a single save-safe transaction.
const PurchaseLimits = preload("res://Scripts/World/BuildingPurchaseLimits.gd")
const NEVER_STORE := ["townhall", "breeder", "breedingstation", "larvamachine"]

static func check(record: Dictionary, is_ghost: bool, moving_or_placing: bool, habitat_read_only: bool = false) -> Dictionary:
	if moving_or_placing or is_ghost:
		return {"ok": false, "reason": "Finish placement or movement first."}
	var raw_name: Variant = record.get("building_name")
	if not raw_name is String or raw_name.strip_edges().is_empty():
		return {"ok": false, "reason": "Building information is unavailable."}
	var key: String = PurchaseLimits.key(raw_name)
	if key in NEVER_STORE:
		return {"ok": false, "reason": "This essential building cannot be stored."}
	var path: Variant = record.get("scene_path")
	if not path is String or not path.begins_with("res://Scenes/Buildings/") or not path.ends_with(".tscn") or path.contains(".."):
		return {"ok": false, "reason": "Building scene is unavailable."}
	# Fail closed on incomplete/corrupt serialized state rather than allowing
	# apply_saved_state to clamp a player's building to a different state.
	for field in ["current_level", "size_x", "size_y", "rotation_steps", "stored_gold", "max_storage", "upgrade_cost"]:
		var value: Variant = record.get(field)
		if not (value is int or value is float):
			return {"ok": false, "reason": "Building state needs review."}
		var number := float(value)
		if not is_finite(number) or number != floor(number) or number < 0 or number > 1000000000:
			return {"ok": false, "reason": "Building state needs review."}
	if int(record.current_level) < 1 or int(record.size_x) < 1 or int(record.size_y) < 1 or int(record.size_x) > 128 or int(record.size_y) > 128 or int(record.rotation_steps) > 3:
		return {"ok": false, "reason": "Building state needs review."}
	if record.has("maintenance_condition"):
		var condition: Variant = record.maintenance_condition
		if not (condition is int or condition is float) or not is_finite(float(condition)) or float(condition) != floor(float(condition)) or float(condition) < 0 or float(condition) > 100:
			return {"ok": false, "reason": "Building condition needs review."}
	if bool(record.get("is_upgrading", false)):
		return {"ok": false, "reason": "Finish the upgrade before storing this building."}
	if PurchaseLimits.is_habitat(raw_name):
		if habitat_read_only:
			return {"ok": false, "reason": "Habitat data needs review before storage."}
		var slots: Variant = record.get("habitat_slots")
		if not slots is Array or slots.size() != 4:
			return {"ok": false, "reason": "Habitat assignments need review before storage."}
		for slot in slots:
			if not slot is String:
				return {"ok": false, "reason": "Habitat assignments need review before storage."}
			if not slot.is_empty():
				return {"ok": false, "reason": "Move the habitat's mutants before storing it."}
	return {"ok": true, "reason": ""}
