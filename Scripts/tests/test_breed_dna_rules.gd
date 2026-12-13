extends SceneTree
## Pure fixture, not run in this no-Godot phase.
const Rules = preload("res://Scripts/World/BreedDnaRules.gd")

func _initialize() -> void:
	for level in range(1, 6):
		assert(Rules.battle_gain(level, true, 0, 0) == 100)
	assert(Rules.battle_gain(6, true, 15, 0) == 15)
	assert(Rules.battle_gain(6, true, 0, 0) == -1)
	assert(Rules.battle_gain(1, false, 0, 1) == 1)
	assert(Rules.battle_gain(20, false, 0, 10) == 10)
	assert(Rules.battle_gain(1, false, 0, 11) == -1)
	assert(Rules.item_gain(98, 10) == 100)
	assert(Rules.item_gain(10, 50) == 60)
	assert(Rules.item_gain(10, 11) == -1)
	assert(Rules.add_gain(-1, 10) == -1)
	assert(Rules.can_begin("a", "b", 100, 100, false, false))
	assert(not Rules.can_begin("a", "a", 100, 100, false, false))
	assert(not Rules.can_begin("a", "b", 99, 100, false, false))
	assert(not Rules.can_begin("a", "b", 100, 100, true, false))
	assert(Rules.cancel_remaining(0.0, 100.0) == 100)
	assert(Rules.cancel_remaining(50.0, 100.0) == 50)
	assert(Rules.cancel_remaining(0.1, 100.0) == 99)
	assert(Rules.cancel_remaining(100.0, 100.0) == -1)
	assert(Rules.cancel_remaining(-1.0, 100.0) == -1)
	print("Breed DNA rules fixture passed")
	quit()
