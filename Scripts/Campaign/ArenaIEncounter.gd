extends RefCounted
## Deterministic draft for one wave. Scaling is provisional, not balance tested.
const BossRules = preload("res://Scripts/Campaign/ArenaIBossRules.gd")
static func build(level: Dictionary, index: int, catalog: Dictionary) -> Dictionary:
	if not level.get("waves") is Array or index < 0 or index >= level.waves.size():
		return {"ok": false, "reason": "invalid_wave"}
	var wave: Variant = level.waves[index]
	if not wave is Dictionary or not wave.get("enemies") is Array or wave.enemies.size() < 2 or wave.enemies.size() > 3:
		return {"ok": false, "reason": "invalid_wave"}
	var raw_level: Variant = level.get("recommended_level")
	if not _whole(raw_level) or float(raw_level) < 1 or float(raw_level) > 50 or not _whole(wave.get("boss_slot")):
		return {"ok": false, "reason": "invalid_level"}
	var boss_slot := int(wave.boss_slot)
	if boss_slot < -1 or boss_slot >= wave.enemies.size():
		return {"ok": false, "reason": "invalid_boss"}
	var opponents: Array[Dictionary] = []
	var difficulty := int(raw_level)
	for i in range(wave.enemies.size()):
		var id: Variant = wave.enemies[i]
		if not id is String or not catalog.has(id) or not catalog[id] is Dictionary:
			return {"ok": false, "reason": "unknown_enemy"}
		var template: Dictionary = catalog[id].duplicate(true)
		if str(template.get("id", "")) != id or ArenaSquad.is_retired(template):
			return {"ok": false, "reason": "invalid_enemy"}
		for stat in ["hp", "attack", "defense", "speed"]:
			if not _whole(template.get(stat)) or float(template[stat]) < 0 or float(template[stat]) > 1000000:
				return {"ok": false, "reason": "invalid_enemy_stats"}
		var extra := difficulty - 1
		template["level"] = difficulty
		template["hp"] = int(template.hp) + 12 * extra
		template["attack"] = int(template.attack) + 3 * extra
		template["defense"] = int(template.defense) + extra
		template["speed"] = int(template.speed) + extra
		if i == boss_slot:
			template["is_boss"] = true
			template["campaign_boss_passive"] = BossRules.for_level(int(level.get("level", 0)))
			template["name"] = "[BOSS] " + str(template.get("name", id))
			template["hp"] = int(round(float(template.hp) * 1.8))
			template["attack"] = int(round(float(template.attack) * 1.25))
		else:
			template["is_boss"] = false
		opponents.append(template)
	return {"ok": true, "enemies": opponents}

static func _whole(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value))
