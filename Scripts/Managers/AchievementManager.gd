extends Node

signal achievement_unlocked(achievement: Dictionary)
signal achievements_updated()

var achievements: Array[Dictionary] = [
	{
		"id": "win_1_battle",
		"title": "First Blood",
		"desc": "Win 1 Arena Battle (+1% Gold Buff)",
		"stat": "arena_wins",
		"target": 1,
		"unlocked": false
	},
	{
		"id": "win_10_battles",
		"title": "Colosseum Champion",
		"desc": "Win 10 Arena Battles (+1% Gold Buff)",
		"stat": "arena_wins",
		"target": 10,
		"unlocked": false
	},
	{
		"id": "collect_2000_gold",
		"title": "Golden Treasury",
		"desc": "Collect 2,000 Gold from Sanctuary (+1% Gold Buff)",
		"stat": "total_gold_collected",
		"target": 2000,
		"unlocked": false
	},
	{
		"id": "splice_first_hybrid",
		"title": "Genetic Architect",
		"desc": "Splice or Merge a Tier 2 Hybrid (+1% Gold Buff)",
		"stat": "hybrids_created",
		"target": 1,
		"unlocked": false
	},
	{
		"id": "level_mutant_10",
		"title": "Apex Evolution",
		"desc": "Reach Mutant Level 10 (+1% Gold Buff)",
		"stat": "highest_mutant_level",
		"target": 10,
		"unlocked": false
	},
	{
		"id": "place_6_buildings",
		"title": "Imperial Planner",
		"desc": "Have 6 Buildings Placed (+1% Gold Buff)",
		"stat": "buildings_count",
		"target": 6,
		"unlocked": false
	}
]

var stats_progress: Dictionary = {
	"arena_wins": 0,
	"total_gold_collected": 0,
	"hybrids_created": 0,
	"highest_mutant_level": 1,
	"buildings_count": 0
}

func get_unlocked_count() -> int:
	var count: int = 0
	for ach in achievements:
		if bool(ach.get("unlocked", false)):
			count += 1
	return count

func get_permanent_gold_bonus_ratio() -> float:
	# Each completed achievement grants a permanent +1% gold generation buff
	return float(get_unlocked_count()) * 0.01

func record_stat_set(stat_key: String, new_value: int) -> void:
	stats_progress[stat_key] = maxi(int(stats_progress.get(stat_key, 0)), new_value)
	_evaluate_all()

func record_stat_add(stat_key: String, delta: int) -> void:
	if delta <= 0:
		return
	stats_progress[stat_key] = int(stats_progress.get(stat_key, 0)) + delta
	_evaluate_all()

func _evaluate_all() -> void:
	var any_new: bool = false
	for ach in achievements:
		if bool(ach.get("unlocked", false)):
			continue
		var key: String = str(ach.get("stat", ""))
		var cur_val: int = int(stats_progress.get(key, 0))
		if cur_val >= int(ach.get("target", 1)):
			ach["unlocked"] = true
			any_new = true
			achievement_unlocked.emit(ach.duplicate())

	if any_new:
		if GameManager and GameManager.has_method("recalculate_gold_multiplier"):
			GameManager.recalculate_gold_multiplier()
		achievements_updated.emit()

func serialize_state() -> Dictionary:
	var unlocked_ids: Array[String] = []
	for ach in achievements:
		if bool(ach.get("unlocked", false)):
			unlocked_ids.append(str(ach.get("id", "")))
	return {
		"unlocked_ids": unlocked_ids,
		"stats_progress": stats_progress.duplicate()
	}

func deserialize_state(data: Dictionary) -> void:
	if data.has("stats_progress") and data["stats_progress"] is Dictionary:
		for k in data["stats_progress"].keys():
			stats_progress[str(k)] = int(data["stats_progress"][k])

	var unlocked_list: Array = data.get("unlocked_ids", [])
	for ach in achievements:
		ach["unlocked"] = unlocked_list.has(str(ach.get("id", "")))

	achievements_updated.emit()
