extends SceneTree
## Disposable pure-rule test. Parsing is not execution; run in a disposable
## Godot user-data environment only when engine testing is permitted.
const Rules = preload("res://Scripts/World/MutantHabitatRules.gd")

func _initialize() -> void:
	assert(Rules.footprint(1) == Vector2i(3, 3))
	assert(Rules.footprint(2) == Vector2i(4, 4))
	assert(Rules.footprint(3) == Vector2i(5, 5))
	assert(Rules.footprint(4) == Vector2i.ZERO)
	assert(Rules.capacity(1) == 2 and Rules.capacity(2) == 3 and Rules.capacity(3) == 4)
	var owned := [
		{"uid": "a", "genes": ["Pyro", "Terra"]},
		{"uid": "b", "genes": ["Pyro"]},
		{"uid": "c", "genes": ["Aqua"]},
	]
	var empty := ["", "", "", ""]
	var first: Dictionary = Rules.assign("Pyro", 1, empty, [empty], owned, "a")
	assert(first.ok and first.corner == 0 and empty == ["", "", "", ""])
	var second: Dictionary = Rules.assign("Pyro", 1, first.slots, [first.slots], owned, "b")
	assert(second.ok and second.corner == 1)
	assert(not Rules.assign("Pyro", 1, second.slots, [second.slots], owned, "c").ok)
	assert(not Rules.assign("Terra", 2, empty, [first.slots], owned, "a").ok)
	assert(not Rules.assign("Terra", 2, empty, [empty], owned, "b").ok)
	assert(not Rules.assign("Pyro", 2, empty, [empty], owned + [{"uid": "a", "genes": ["Pyro"]}], "a").ok)
	var removed: Dictionary = Rules.remove(second.slots, 0)
	assert(removed.ok and removed.slots == ["", "b", "", ""])
	assert(second.slots == ["a", "b", "", ""])
	var reused: Dictionary = Rules.assign("Terra", 2, empty, [removed.slots, empty], owned, "a")
	assert(reused.ok and reused.corner == 0)
	print("Mutant habitat pure rules passed")
	quit()
