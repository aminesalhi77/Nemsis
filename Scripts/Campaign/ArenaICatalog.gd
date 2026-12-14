extends RefCounted
## Arena I encounter and reward data is integrated but remains provisional
## until runtime verification and playtesting establish that it is balanced.
const DATA_PATH := "res://Data/Campaign/ArenaI.json"
const TOTAL_LEVELS := 100
const DNA_ITEMS = preload("res://Scripts/World/BreedDnaItems.gd")
const DEFINITIONS = preload("res://Scripts/Campaign/ArenaIRewardDefinitions.gd")

static func load_catalog(mutants: Dictionary = {}) -> Dictionary:
	if not FileAccess.file_exists(DATA_PATH):
		return {"ok": false, "reason": "missing_campaign_data"}
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if not file:
		return {"ok": false, "reason": "unreadable_campaign_data"}
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or data.get("schema_version") != 1 or data.get("arena_id") != "arena_i" or not data.get("levels") is Array or data.levels.size() != TOTAL_LEVELS:
		return {"ok": false, "reason": "invalid_campaign_data"}
	for i in range(TOTAL_LEVELS):
		var level: Variant = data.levels[i]
		if not level is Dictionary or level.get("level") != i + 1 or not level.get("boss") is bool or not _whole(level.get("recommended_level")) or int(level.recommended_level) < 1 or int(level.recommended_level) > 1000 or not level.get("waves") is Array or level.waves.is_empty():
			return {"ok": false, "reason": "invalid_level_data"}
		if level.boss != ((i + 1) % 5 == 0):
			return {"ok": false, "reason": "invalid_boss_schedule"}
		var boss_count := 0
		for wave in level.waves:
			if not wave is Dictionary or not wave.get("enemies") is Array or wave.enemies.size() < 2 or wave.enemies.size() > 3 or not _whole(wave.get("boss_slot")):
				return {"ok": false, "reason": "invalid_wave"}
			var boss_slot := int(wave.boss_slot)
			if boss_slot < -1 or boss_slot >= wave.enemies.size():
				return {"ok": false, "reason": "invalid_boss_slot"}
			if boss_slot >= 0:
				boss_count += 1
			for enemy in wave.enemies:
				if not enemy is String or enemy.is_empty() or (not mutants.is_empty() and not mutants.has(enemy)):
					return {"ok": false, "reason": "invalid_enemy"}
		if boss_count != (1 if level.boss else 0):
			return {"ok": false, "reason": "invalid_boss_count"}
		for key in ["first_clear_rewards", "repeat_rewards"]:
			if not level.get(key) is Array:
				return {"ok": false, "reason": "invalid_rewards"}
			for reward in level[key]:
				if not reward is Dictionary or not _whole(reward.get("amount")) or float(reward.amount) <= 0 or float(reward.amount) > 1000000000000:
					return {"ok": false, "reason": "invalid_reward"}
				match str(reward.get("type", "")):
					"gold", "mutant_xp": pass
					"item":
						if not DNA_ITEMS.ITEMS.has(str(reward.get("item_id", ""))):
							return {"ok": false, "reason": "unsupported_item"}
					"building":
						if str(reward.get("building_id", "")) not in DEFINITIONS.BUILDINGS:
							return {"ok": false, "reason": "unsupported_building"}
					"larva":
						var id := str(reward.get("mutant_id", ""))
						if id.is_empty() or (not mutants.is_empty() and not mutants.has(id)):
							return {"ok": false, "reason": "unknown_larva"}
					_:
						return {"ok": false, "reason": "unsupported_reward"}
	return {"ok": true, "data": data}

static func _whole(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value))
