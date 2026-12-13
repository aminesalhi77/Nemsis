extends SceneTree
## Pure fixture; not executed in this no-Godot phase.
const Rules = preload("res://Scripts/World/BreederOutcomeRules.gd")
func _initialize() -> void:
	var a := {"genes": ["Pyro"]}
	var b := {"genes": ["Aqua"]}
	var catalog := {
		"p": {"id": "p", "rarity": "Common", "genes": ["Pyro"]},
		"q": {"id": "q", "rarity": "Epic", "genes": ["Aqua", "Mecha"]},
		"x": {"id": "x", "rarity": "Rare", "genes": ["Terra"]},
		"wrong": {"id": "other", "rarity": "Legendary", "genes": ["Pyro"]},
	}
	var result := Rules.candidates(a, b, catalog, ["q", "p", "p", "x", "wrong"])
	assert(result.ok and result.buckets.Common == ["p"] and result.buckets.Epic == ["q"] and result.buckets.Rare.is_empty())
	assert(not Rules.candidates({}, b, catalog, ["p"]).ok)
	var weights := {"Common": 70, "Rare": 20, "Epic": 10, "Legendary": 0}
	var effective := Rules.effective_weights(result.buckets, weights)
	assert(effective.ok and effective.total == 80 and effective.weights.Rare == 0)
	assert(Rules.select(result.buckets, weights, 69, 0).id == "p")
	assert(Rules.select(result.buckets, weights, 70, 0).id == "q")
	assert(not Rules.select(result.buckets, weights, 80, 0).ok)
	assert(not Rules.select(result.buckets, weights, 0, 1).ok)
	assert(not Rules.effective_weights(result.buckets, {}).ok)
	print("Breeder outcome rules fixture passed")
	quit()
