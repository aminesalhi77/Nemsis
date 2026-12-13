extends SceneTree
const Recovery = preload("res://Scripts/World/SaveRecoveryRules.gd")
func _save(revision: Variant) -> Dictionary:
	return {"save_revision": revision, "inventory": {}, "owned_mutants": [], "buildings_placed": []}

func _initialize() -> void:
	assert(Recovery.choose({}, {}) == "")
	assert(Recovery.choose({"version": 3}, {}) == "primary")
	assert(Recovery.choose({"version": 3}, {"version": 3}) == "primary")
	assert(Recovery.choose(_save(7), _save(8)) == "backup")
	assert(Recovery.choose(_save(9), _save(8)) == "primary")
	assert(Recovery.choose(_save("bad"), _save(1)) == "backup")
	assert(Recovery.choose(_save(1), _save(-1)) == "primary")
	assert(Recovery.choose({"save_revision": 20}, _save(1)) == "backup")
	var conflicting: Dictionary = _save(8)
	conflicting["owned_mutants"] = [{"uid": "other"}]
	assert(Recovery.choose(_save(8), conflicting) == "")
	assert(Recovery.choose({"version": 3}, {"version": 2}) == "primary")
	quit()
