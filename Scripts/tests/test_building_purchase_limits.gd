extends SceneTree
## Pure limits fixture; requires Godot and has not been run here.
const Limits = preload("res://Scripts/World/BuildingPurchaseLimits.gd")

func _initialize() -> void:
	var habitats: Array = [2, 3, 4, 5, 6, 7, 8, 9, 10, 12]
	var mines: Array = [1, 2, 2, 3, 3, 4, 4, 5, 5, 6]
	var vaults: Array = [1, 1, 2, 2, 2, 3, 3, 3, 4, 4]
	for level in range(1, 11):
		for gene in ["Pyro", "Terra", "Aqua", "Mecha", "Aether", "Umbra", "Prism"]:
			assert(Limits.is_habitat(gene + "Habitat"))
			assert(Limits.limit(gene + "Habitat", level) == habitats[level - 1])
		assert(Limits.limit("GoldMine", level) == mines[level - 1])
		assert(Limits.limit("GoldVault", level) == vaults[level - 1])
		assert(Limits.limit("TownHall", level) == 1)
		assert(Limits.limit("Breeder", level) == 1)
	assert(Limits.limit("PyroHabitat", 0) == habitats[0])
	assert(Limits.limit("PyroHabitat", 99) == habitats[9])
	print("Building purchase limits fixture passed")
	quit()
