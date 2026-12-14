extends RefCounted
## Pure wave lifecycle. The combat scene owns presentation and supplies the
## actual end-of-wave HP; this object never saves, awards, or starts combat.
## A fresh instance represents one attempt and cannot be resumed after defeat.
var _waves: Array = []
var _index := -1
var _health: Dictionary = {}
var _max_health: Dictionary = {}
var _state := "uninitialized"

func begin(waves: Array, squad_health: Dictionary) -> Dictionary:
	if _state != "uninitialized" or waves.is_empty() or squad_health.is_empty() or squad_health.size() > 3:
		return {"ok": false, "reason": "invalid_start"}
	for wave in waves:
		if not wave is Dictionary or not wave.get("enemies") is Array or wave.enemies.size() < 2 or wave.enemies.size() > 3:
			return {"ok": false, "reason": "invalid_wave"}
		for identity in wave.enemies:
			if not identity is String or identity.is_empty():
				return {"ok": false, "reason": "invalid_enemy"}
	var starts := {}
	var caps := {}
	for uid in squad_health:
		if not uid is String or uid.is_empty() or not squad_health[uid] is Dictionary:
			return {"ok": false, "reason": "invalid_squad"}
		var record: Dictionary = squad_health[uid]
		if not _whole(record.get("hp")) or not _whole(record.get("max_hp")):
			return {"ok": false, "reason": "invalid_health"}
		var hp := int(record.hp)
		var maximum := int(record.max_hp)
		if maximum < 1 or maximum > 1000000000 or hp < 1 or hp > maximum:
			return {"ok": false, "reason": "invalid_health"}
		starts[uid] = hp
		caps[uid] = maximum
	_waves = waves.duplicate(true)
	_health = starts
	_max_health = caps
	_index = 0
	_state = "fighting"
	return current_wave()

func current_wave() -> Dictionary:
	if _state != "fighting":
		return {"ok": false, "reason": "no_active_wave"}
	return {"ok": true, "index": _index, "total": _waves.size(), "wave": _waves[_index].duplicate(true), "health": _health.duplicate(true)}

## Result HP must include each original UID once; dead fighters remain at zero.
## Damage, status effects and healing are handled by the combat engine.
func finish_wave(expected_index: int, won: bool, health: Dictionary) -> Dictionary:
	if _state != "fighting":
		return {"ok": false, "reason": "no_active_wave"}
	if expected_index != _index:
		return {"ok": false, "reason": "stale_wave_result"}
	if health.size() != _health.size():
		return {"ok": false, "reason": "invalid_health"}
	var survivors := 0
	var next_health := {}
	for uid in _health:
		if not health.has(uid) or not _whole(health[uid]):
			return {"ok": false, "reason": "invalid_health"}
		var hp := int(health[uid])
		if hp < 0 or hp > int(_max_health[uid]) or (int(_health[uid]) == 0 and hp != 0):
			return {"ok": false, "reason": "invalid_health"}
		next_health[uid] = hp
		if hp > 0:
			survivors += 1
	if won and survivors == 0:
		return {"ok": false, "reason": "invalid_victory"}
	_health = next_health
	if not won:
		_state = "defeated"
		return {"ok": true, "state": _state}
	if _index + 1 >= _waves.size():
		_state = "victory"
		return {"ok": true, "state": _state, "health": _health.duplicate(true)}
	_index += 1
	var result := current_wave()
	result["state"] = "next_wave"
	return result

static func _whole(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value))
