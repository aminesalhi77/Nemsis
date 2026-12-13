extends RefCounted
## Copy-only proposed state transitions. Callers must validate offspring genes,
## catalog eligibility and roll policy before start, then commit the returned
## station, roster and inventory together. BreederBuilding calls this helper;
## it does not itself guarantee atomic or durable saves.
const Dna = preload("res://Scripts/World/BreedDnaRules.gd")

static func _whole(value: Variant) -> bool:
	if not value is int and not value is float:
		return false
	var number: float = float(value)
	return is_finite(number) and number >= 0.0 and number == floor(number) and number <= 1000000000000.0

static func _parent_indices(roster: Array, first_uid: String, second_uid: String) -> Array:
	var first := -1
	var second := -1
	for i in range(roster.size()):
		var mutant: Variant = roster[i]
		if not mutant is Dictionary:
			continue
		if mutant.get("uid") == first_uid:
			if first >= 0:
				return []
			first = i
		if mutant.get("uid") == second_uid:
			if second >= 0:
				return []
			second = i
	if first < 0 or second < 0 or first == second:
		return []
	return [first, second]

static func start(station: Dictionary, roster: Array, first_uid: String, second_uid: String, busy_uids: Array, outcome_id: String, now: int, duration: int) -> Dictionary:
	if not station.is_empty():
		return {"ok": false, "reason": "station_busy"}
	if now <= 0 or duration <= 0 or now > 1000000000000 or duration > 1000000000000 - now or outcome_id.is_empty():
		return {"ok": false, "reason": "invalid_parameters"}
	var indices: Array = _parent_indices(roster, first_uid, second_uid)
	if indices.size() != 2:
		return {"ok": false, "reason": "parents_missing_or_ambiguous"}
	var first: Variant = roster[indices[0]].get("breed_dna", 0)
	var second: Variant = roster[indices[1]].get("breed_dna", 0)
	if not _whole(first) or not _whole(second):
		return {"ok": false, "reason": "invalid_dna"}
	if not Dna.can_begin(first_uid, second_uid, int(first), int(second), first_uid in busy_uids, second_uid in busy_uids):
		return {"ok": false, "reason": "parents_not_ready"}
	# Persist the chosen result at start; reopening/claiming cannot reroll it.
	return {"ok": true, "station": {"parent_uids": [first_uid, second_uid], "started_at": now, "duration": duration, "outcome_id": outcome_id}}

static func _inspect(station: Dictionary, roster: Array, now: int) -> Dictionary:
	var ids: Variant = station.get("parent_uids")
	var started: Variant = station.get("started_at")
	var duration: Variant = station.get("duration")
	var outcome: Variant = station.get("outcome_id")
	if not ids is Array or ids.size() != 2 or not ids[0] is String or not ids[1] is String or ids[0].is_empty() or ids[1].is_empty() or ids[0] == ids[1]:
		return {"ok": false, "reason": "invalid_station"}
	if not _whole(started) or not _whole(duration) or int(started) <= 0 or int(duration) <= 0 or int(duration) > 1000000000000 - int(started) or not outcome is String or outcome.is_empty() or now < int(started):
		return {"ok": false, "reason": "invalid_station"}
	var indices: Array = _parent_indices(roster, ids[0], ids[1])
	if indices.size() != 2:
		return {"ok": false, "reason": "parents_missing_or_ambiguous"}
	for index in indices:
		var dna: Variant = roster[index].get("breed_dna")
		if not _whole(dna) or int(dna) != 100:
			return {"ok": false, "reason": "parent_dna_changed"}
	return {"ok": true, "indices": indices, "elapsed": now - int(started), "duration": int(duration), "outcome_id": outcome}

static func cancel(station: Dictionary, roster: Array, now: int) -> Dictionary:
	var state: Dictionary = _inspect(station, roster, now)
	if not state.ok:
		return state
	var remaining: int = Dna.cancel_remaining(float(state.elapsed), float(state.duration))
	if remaining < 0:
		return {"ok": false, "reason": "already_finished"}
	var updated: Array = roster.duplicate(true)
	for index in state.indices:
		updated[index]["breed_dna"] = remaining
	return {"ok": true, "station": {}, "roster": updated, "remaining": remaining}

static func complete(station: Dictionary, roster: Array, inventory: Dictionary, catalog: Dictionary, now: int) -> Dictionary:
	var state: Dictionary = _inspect(station, roster, now)
	if not state.ok:
		return state
	if state.elapsed < state.duration:
		return {"ok": false, "reason": "not_finished"}
	var template: Variant = catalog.get(state.outcome_id)
	if not template is Dictionary or template.is_empty():
		return {"ok": false, "reason": "unknown_outcome"}
	var key: String = "larva:" + state.outcome_id
	var count: Variant = inventory.get(key, 0)
	if not _whole(count) or int(count) >= 1000000000000:
		return {"ok": false, "reason": "invalid_inventory"}
	var new_roster: Array = roster.duplicate(true)
	for index in state.indices:
		new_roster[index]["breed_dna"] = 0
	var new_inventory: Dictionary = inventory.duplicate(true)
	new_inventory[key] = int(count) + 1
	return {"ok": true, "station": {}, "roster": new_roster, "inventory": new_inventory, "item_id": key}
