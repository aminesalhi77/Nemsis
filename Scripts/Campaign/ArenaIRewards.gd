extends RefCounted
## Copy-only first-clear or repeat reward proposal. This is NOT a victory authority or
## a persistence layer: callers must prove combat victory and commit the
## proposed progress, gold, inventory and roster in ONE save transaction.
const DNA_ITEMS = preload("res://Scripts/World/BreedDnaItems.gd")
const DEFINITIONS = preload("res://Scripts/Campaign/ArenaIRewardDefinitions.gd")
const LIMIT := 1000000000000

static func propose(level: Dictionary, highest_cleared: int, gold: int, inventory: Dictionary, roster: Array, team_uids: Array, catalog: Dictionary, max_level: int) -> Dictionary:
	if highest_cleared < 0 or highest_cleared > 100 or gold < 0 or gold > LIMIT or max_level < 1 or max_level > 1000:
		return {"ok": false, "reason": "invalid_state"}
	if not _whole(level.get("level")):
		return {"ok": false, "reason": "invalid_level"}
	var number := int(level.level)
	if number < 1 or number > 100 or number > highest_cleared + 1:
		return {"ok": false, "reason": "locked_level"}
	# The attempt controller, not this pure function, guarantees one commit per
	# completed in-memory attempt. Attempts are never resumed after a restart.
	var already_cleared := number <= highest_cleared
	var reward_key := "repeat_rewards" if already_cleared else "first_clear_rewards"
	if not level.get(reward_key) is Array or team_uids.is_empty() or team_uids.size() > 3:
		return {"ok": false, "reason": "invalid_rewards_or_team"}
	var roster_copy := roster.duplicate(true)
	var inventory_copy := inventory.duplicate(true)
	var indices: Array[int] = []
	var seen := {}
	for uid in team_uids:
		if not uid is String or uid.is_empty() or seen.has(uid):
			return {"ok": false, "reason": "invalid_team"}
		seen[uid] = true
		var matches := 0
		var index := -1
		for i in range(roster_copy.size()):
			if roster_copy[i] is Dictionary and roster_copy[i].get("uid") == uid:
				matches += 1
				index = i
		if matches != 1:
			return {"ok": false, "reason": "invalid_team"}
		indices.append(index)
	var new_gold := gold
	var leveled: Array = []
	for reward in level[reward_key]:
		if not reward is Dictionary or not _whole(reward.get("amount")):
			return {"ok": false, "reason": "invalid_reward"}
		var amount := int(reward.amount)
		if amount <= 0 or amount > LIMIT:
			return {"ok": false, "reason": "invalid_reward"}
		match str(reward.get("type", "")):
			"gold":
				if new_gold > LIMIT - amount:
					return {"ok": false, "reason": "gold_overflow"}
				new_gold += amount
			"item", "larva", "building":
				var item_id := ""
				if reward.type == "item":
					item_id = str(reward.get("item_id", ""))
					if not DNA_ITEMS.ITEMS.has(item_id):
						return {"ok": false, "reason": "unsupported_item"}
				elif reward.type == "building":
					var building_id := str(reward.get("building_id", ""))
					if building_id not in DEFINITIONS.BUILDINGS:
						return {"ok": false, "reason": "unsupported_building"}
					item_id = "building:" + building_id
				else:
					var mutant_id := str(reward.get("mutant_id", ""))
					if not catalog.has(mutant_id) or not catalog[mutant_id] is Dictionary:
						return {"ok": false, "reason": "unknown_larva"}
					item_id = "larva:" + mutant_id
				var count: Variant = inventory_copy.get(item_id, 0)
				if not _whole(count) or float(count) < 0 or float(count) > LIMIT - amount:
					return {"ok": false, "reason": "invalid_inventory"}
				inventory_copy[item_id] = int(count) + amount
			"mutant_xp":
				for index in indices:
					var mutant: Dictionary = roster_copy[index]
					var current: Variant = mutant.get("level", 1)
					var existing_xp: Variant = mutant.get("xp", 0)
					if not _whole(current) or not _whole(existing_xp) or float(current) < 1 or float(current) > max_level or float(existing_xp) < 0 or float(existing_xp) > LIMIT - amount:
						return {"ok": false, "reason": "invalid_mutant"}
					var current_level := int(current)
					if current_level == max_level:
						continue
					var xp := int(existing_xp) + amount
					var before := current_level
					while current_level < max_level and xp >= 100 * current_level:
						xp -= 100 * current_level
						current_level += 1
					var gained := current_level - before
					mutant["xp"] = xp
					if gained > 0:
						for stat in ["hp", "attack", "defense", "speed"]:
							var value: Variant = mutant.get(stat, {"hp": 200, "attack": 30, "defense": 10, "speed": 50}[stat])
							if not _whole(value) or float(value) < 0 or float(value) > LIMIT - 16 * gained:
								return {"ok": false, "reason": "invalid_mutant"}
						mutant["level"] = current_level
						mutant["hp"] = int(mutant.get("hp", 200)) + 16 * gained
						mutant["attack"] = int(mutant.get("attack", 30)) + 4 * gained
						mutant["defense"] = int(mutant.get("defense", 10)) + gained
						mutant["speed"] = int(mutant.get("speed", 50)) + 2 * gained
						if mutant.uid not in leveled:
							leveled.append(mutant.uid)
			_:
				return {"ok": false, "reason": "unsupported_reward"}
	return {"ok": true, "already_cleared": already_cleared, "highest_cleared": maxi(highest_cleared, number), "gold": new_gold, "inventory": inventory_copy, "roster": roster_copy, "leveled": leveled}

static func _whole(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value))
