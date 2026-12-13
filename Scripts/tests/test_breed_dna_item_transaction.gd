extends SceneTree
## Copy-only fixture; Godot not run here.
const Tx = preload("res://Scripts/World/BreedDnaItemTransaction.gd")
func _initialize() -> void:
	var roster := [{"uid": "a", "breed_dna": 95, "extra": {"keep": true}}, {"uid": "b"}]
	var inventory := {"breed_dna_10": 2, "other": 8}
	var updated := Tx.apply(roster, inventory, "a", "breed_dna_10", [])
	assert(updated.ok and updated.dna == 100 and updated.roster[0].extra.keep)
	assert(updated.inventory.breed_dna_10 == 1 and inventory.breed_dna_10 == 2 and roster[0].breed_dna == 95)
	assert(not Tx.apply(roster, inventory, "a", "breed_dna_10", ["a"]).ok)
	assert(not Tx.apply(updated.roster, inventory, "a", "breed_dna_10", []).ok)
	assert(not Tx.apply(roster + [roster[0]], inventory, "a", "breed_dna_10", []).ok)
	assert(not Tx.apply(roster, inventory, "b", "unknown", []).ok)
	var single := Tx.apply(roster, {"breed_dna_01": 1}, "b", "breed_dna_01", [])
	assert(single.ok and single.dna == 1 and not single.inventory.has("breed_dna_01"))
	print("Breed DNA item transaction fixture passed")
	quit()
