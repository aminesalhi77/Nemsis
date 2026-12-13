extends SceneTree
## Isolated copy-only fixture; not run here without Godot.
const Tx = preload("res://Scripts/World/BreederTransaction.gd")

func _initialize() -> void:
	var roster: Array = [{"uid": "a", "breed_dna": 100, "extra": {"keep": true}}, {"uid": "b", "breed_dna": 100}]
	var before: Array = roster.duplicate(true)
	var inventory: Dictionary = {"larva:child": 2, "other": 7}
	var catalog: Dictionary = {"child": {"id": "child"}}
	var start: Dictionary = Tx.start({}, roster, "a", "b", [], "child", 1000, 100)
	assert(start.ok and roster == before)
	assert(not Tx.start(start.station, roster, "a", "b", [], "child", 1000, 100).ok)
	assert(not Tx.start({}, roster, "a", "b", ["a"], "child", 1000, 100).ok)
	assert(not Tx.start({}, roster + [roster[0]], "a", "b", [], "child", 1000, 100).ok)
	assert(not Tx.complete(start.station, roster, inventory, catalog, 1099).ok)
	var cancelled: Dictionary = Tx.cancel(start.station, roster, 1050)
	assert(cancelled.ok and cancelled.remaining == 50 and cancelled.roster[0].breed_dna == 50 and cancelled.roster[1].breed_dna == 50)
	assert(roster == before and inventory["larva:child"] == 2)
	assert(not Tx.cancel(start.station, roster, 1100).ok)
	var done: Dictionary = Tx.complete(start.station, roster, inventory, catalog, 1100)
	assert(done.ok and done.station.is_empty() and done.inventory["larva:child"] == 3)
	assert(done.roster[0].breed_dna == 0 and done.roster[1].breed_dna == 0 and done.roster[0].extra.keep)
	assert(roster == before and inventory["larva:child"] == 2)
	assert(not Tx.complete(done.station, done.roster, done.inventory, catalog, 1100).ok)
	assert(not Tx.complete(start.station, roster, inventory, {}, 1100).ok)
	var malformed: Dictionary = start.station.duplicate(true)
	malformed["duration"] = 0
	assert(not Tx.complete(malformed, roster, inventory, catalog, 1100).ok)
	print("Breeder transaction fixture passed")
	quit()
