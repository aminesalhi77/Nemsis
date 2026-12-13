extends RefCounted
## Copy-only inspection of serialized breeder state. Malformed records fail
## closed: a caller must not remove or modify DNA of possibly locked mutants.
static func _whole(value: Variant) -> bool:
	if not value is int and not value is float:
		return false
	var n: float = float(value)
	return is_finite(n) and n == floor(n) and n >= 0.0 and n <= 1000000000000.0

static func inspect(records: Array) -> Dictionary:
	var busy := {}
	for value in records:
		if not value is Dictionary:
			continue
		var name: String = str(value.get("building_name", "")).to_lower().replace(" ", "")
		if name != "breeder" and not value.has("breeding_state"):
			continue
		var state: Variant = value.get("breeding_state", {})
		if not state is Dictionary:
			return {"ok": false, "reason": "invalid_station"}
		if state.is_empty():
			continue
		var ids: Variant = state.get("parent_uids")
		var started: Variant = state.get("started_at")
		var duration: Variant = state.get("duration")
		var outcome: Variant = state.get("outcome_id")
		if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String:
			return {"ok": false, "reason": "invalid_station"}
		if ids[0].is_empty() or ids[1].is_empty() or ids[0] == ids[1] or busy.has(ids[0]) or busy.has(ids[1]):
			return {"ok": false, "reason": "invalid_station"}
		if not _whole(started) or not _whole(duration) or int(started) <= 0 or int(duration) <= 0 or int(duration) > 1000000000000 - int(started) or not outcome is String or outcome.is_empty():
			return {"ok": false, "reason": "invalid_station"}
		busy[ids[0]] = true
		busy[ids[1]] = true
	return {"ok": true, "uids": busy.keys()}
