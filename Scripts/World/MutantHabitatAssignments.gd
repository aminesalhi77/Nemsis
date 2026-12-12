extends RefCounted
## Copy-only assignment transaction for a future habitat integration.
## This is intentionally NOT wired to live saves, UI, roster mutation, or store.
## A future caller must serialize a unique, stable habitat_id on each habitat,
## coordinate with the live building tree and persist the result atomically.
const Rules = preload("res://Scripts/World/MutantHabitatRules.gd")

## Validate all habitat records, including uniqueness of habitat IDs and slots.
## Do not repair unknown or damaged records: that could silently lose mutants.
static func inspect(records: Array, owned: Array) -> Dictionary:
	var ids := {}
	var occupied := {}
	var roster := {}
	for entry in owned:
		if not entry is Dictionary:
			continue
		var uid: String = str(entry.get("uid", ""))
		if uid.is_empty():
			continue
		if roster.has(uid):
			roster[uid] = null
		else:
			roster[uid] = entry
	for record in records:
		if not record is Dictionary:
			return {"ok": false, "reason": "invalid_record"}
		if not record.has("habitat_id"):
			# Partial habitat metadata is not an ordinary legacy building.
			if record.has("habitat_gene") or record.has("habitat_slots"):
				return {"ok": false, "reason": "invalid_habitat_id"}
			# Non-habitat legacy buildings must pass through unchanged.
			continue
		var id_value: Variant = record.get("habitat_id")
		var gene_value: Variant = record.get("habitat_gene")
		var slots: Variant = record.get("habitat_slots")
		var level_value: Variant = record.get("current_level")
		if not id_value is String or id_value.is_empty() or ids.has(id_value):
			return {"ok": false, "reason": "invalid_habitat_id"}
		# JSON numbers may be represented as floats after a save round trip.
		if not gene_value is String or gene_value not in Rules.GENES or (not level_value is int and not level_value is float) or level_value not in [1, 2, 3]:
			return {"ok": false, "reason": "invalid_habitat"}
		var level := int(level_value)
		if not slots is Array or slots.size() != 4:
			return {"ok": false, "reason": "invalid_slots"}
		ids[id_value] = true
		var count := 0
		for uid in slots:
			if not uid is String:
				return {"ok": false, "reason": "invalid_slots"}
			if uid.is_empty():
				continue
			count += 1
			if occupied.has(uid):
				return {"ok": false, "reason": "duplicate_assignment"}
			if not roster.has(uid) or not roster[uid] is Dictionary:
				return {"ok": false, "reason": "missing_or_duplicate_mutant"}
			var mutant: Dictionary = roster[uid]
			var genes: Variant = mutant.get("genes")
			if not genes is Array or gene_value not in genes:
				return {"ok": false, "reason": "gene_mismatch"}
			occupied[uid] = id_value
		if count > Rules.capacity(level):
			return {"ok": false, "reason": "over_capacity"}
	return {"ok": true, "occupied": occupied}

## The reviewed snapshot must still match at commit time. The returned copy
## preserves unrelated and unknown fields, and the caller must handle saving.
static func assign(records: Array, reviewed: Array, owned: Array, habitat_id: String, uid: String) -> Dictionary:
	if records != reviewed:
		return {"ok": false, "reason": "stale_snapshot"}
	var state: Dictionary = inspect(records, owned)
	if not state.ok:
		return state
	var all_slots: Array = []
	var index := -1
	for i in range(records.size()):
		if records[i] is Dictionary and records[i].has("habitat_id"):
			all_slots.append(records[i]["habitat_slots"])
			if records[i]["habitat_id"] == habitat_id:
				index = i
	if index < 0:
		return {"ok": false, "reason": "habitat_not_found"}
	var record: Dictionary = records[index]
	var result: Dictionary = Rules.assign(record["habitat_gene"], int(record["current_level"]), record["habitat_slots"], all_slots, owned, uid)
	if not result.ok:
		return result
	var updated: Array = records.duplicate(true)
	updated[index]["habitat_slots"] = result.slots
	return {"ok": true, "records": updated, "corner": result.corner}

static func remove(records: Array, reviewed: Array, owned: Array, habitat_id: String, corner: int) -> Dictionary:
	if records != reviewed:
		return {"ok": false, "reason": "stale_snapshot"}
	var state: Dictionary = inspect(records, owned)
	if not state.ok:
		return state
	for i in range(records.size()):
		var record: Dictionary = records[i]
		if record.get("habitat_id", "") == habitat_id and not habitat_id.is_empty():
			var result: Dictionary = Rules.remove(record["habitat_slots"], corner)
			if not result.ok:
				return result
			var updated: Array = records.duplicate(true)
			updated[i]["habitat_slots"] = result.slots
			return {"ok": true, "records": updated}
	return {"ok": false, "reason": "habitat_not_found"}
