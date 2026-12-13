extends RefCounted
## Copy-only item-use operation. The future controller must commit roster and
## inventory together with error handling; no live inventory is changed here.
const Items = preload("res://Scripts/World/BreedDnaItems.gd")
const Rules = preload("res://Scripts/World/BreedDnaRules.gd")
const RosterRules = preload("res://Scripts/UI/BreederRosterRules.gd")

static func apply(roster: Array, inventory: Dictionary, uid: String, item_id: String, busy_uids: Array) -> Dictionary:
	var info: Dictionary = Items.item_data(item_id)
	if info.is_empty() or uid.is_empty() or uid in busy_uids:
		return {"ok": false, "reason": "unavailable"}
	var count: Variant = inventory.get(item_id, 0)
	if not count is int and not count is float:
		return {"ok": false, "reason": "invalid_inventory"}
	var amount: float = float(count)
	if not is_finite(amount) or amount != floor(amount) or amount <= 0 or amount > 1000000000:
		return {"ok": false, "reason": "invalid_inventory"}
	var target := -1
	for i in range(roster.size()):
		if roster[i] is Dictionary and roster[i].get("uid") == uid:
			if target >= 0:
				return {"ok": false, "reason": "ambiguous_mutant"}
			target = i
	if target < 0:
		return {"ok": false, "reason": "missing_mutant"}
	var current: int = RosterRules.dna(roster[target])
	if current < 0:
		return {"ok": false, "reason": "invalid_dna"}
	if current == 100:
		return {"ok": false, "reason": "already_full"}
	var updated_dna: int = Rules.item_gain(current, int(info.get("gain", 0)))
	if updated_dna < 0:
		return {"ok": false, "reason": "invalid_item"}
	var updated_roster: Array = roster.duplicate(true)
	var updated_inventory: Dictionary = inventory.duplicate(true)
	updated_roster[target]["breed_dna"] = updated_dna
	if int(amount) == 1:
		updated_inventory.erase(item_id)
	else:
		updated_inventory[item_id] = int(amount) - 1
	return {"ok": true, "roster": updated_roster, "inventory": updated_inventory, "dna": updated_dna}
