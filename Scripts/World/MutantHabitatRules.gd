extends RefCounted
## Pure habitat rules. Not yet connected to store, buildings, or save data.
## These helpers do not mutate their inputs; callers must persist assignments.

const GENES := ["Pyro", "Terra", "Aqua", "Mecha", "Aether", "Umbra", "Prism"]
const SIDES := [3, 4, 5]
const CAPACITIES := [2, 3, 4]

static func footprint(level: int) -> Vector2i:
	if level < 1 or level > SIDES.size():
		return Vector2i.ZERO
	var side: int = SIDES[level - 1]
	return Vector2i(side, side)

static func capacity(level: int) -> int:
	if level < 1 or level > CAPACITIES.size():
		return 0
	return CAPACITIES[level - 1]

## `slots` is an array of four entries, each an empty string or owned UID.
## Empty corners remain stable after removing a mutant.
## `all_slots` includes the target habitat and every other habitat: checking
## ownership globally avoids assigning one instance to multiple habitats.
static func assign(gene: String, level: int, slots: Array, all_slots: Array, owned: Array, uid: String) -> Dictionary:
	if gene not in GENES or capacity(level) == 0 or slots.size() != 4 or uid.is_empty():
		return {"ok": false, "reason": "invalid_input"}
	var count := 0
	for slot in slots:
		if not slot is String:
			return {"ok": false, "reason": "invalid_slots"}
		if slot == uid:
			return {"ok": false, "reason": "already_assigned"}
		if not slot.is_empty():
			count += 1
	if count >= capacity(level):
		return {"ok": false, "reason": "full"}
	for habitat_slots in all_slots:
		if not habitat_slots is Array or habitat_slots.size() != 4:
			return {"ok": false, "reason": "invalid_slots"}
		for other in habitat_slots:
			if not other is String:
				return {"ok": false, "reason": "invalid_slots"}
			if other == uid:
				return {"ok": false, "reason": "already_assigned"}
	# Fail closed on duplicate UIDs or missing/invalid gene data in old saves.
	var match_count := 0
	var compatible := false
	for mutant in owned:
		if mutant is Dictionary and str(mutant.get("uid", "")) == uid:
			match_count += 1
			var genes: Variant = mutant.get("genes", null)
			if genes is Array and gene in genes:
				compatible = true
	if match_count != 1:
		return {"ok": false, "reason": "ambiguous_or_missing_mutant"}
	if not compatible:
		return {"ok": false, "reason": "gene_mismatch"}
	var result: Array = slots.duplicate()
	var corner := result.find("")
	if corner < 0:
		return {"ok": false, "reason": "full"}
	result[corner] = uid
	return {"ok": true, "slots": result, "corner": corner}

static func remove(slots: Array, corner: int) -> Dictionary:
	if slots.size() != 4 or corner < 0 or corner >= 4:
		return {"ok": false, "reason": "invalid_input"}
	for slot in slots:
		if not slot is String:
			return {"ok": false, "reason": "invalid_slots"}
	if slots[corner].is_empty():
		return {"ok": false, "reason": "empty"}
	var result: Array = slots.duplicate()
	result[corner] = ""
	return {"ok": true, "slots": result}
