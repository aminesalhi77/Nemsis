extends RefCounted
## Local definitions only. Do not grant/consume these through legacy inventory
## until the dedicated, save-safe item-use flow is connected.
const ITEMS := {
	"breed_dna_01": {"gain": 1, "name": "Breed DNA 1%", "icon": "res://Assets/Items/BreedDNA/BreedDNA_01.png"},
	"breed_dna_10": {"gain": 10, "name": "Breed DNA 10%", "icon": "res://Assets/Items/BreedDNA/BreedDNA_10.png"},
	"breed_dna_50": {"gain": 50, "name": "Breed DNA 50%", "icon": "res://Assets/Items/BreedDNA/BreedDNA_50.png"},
	"breed_dna_100": {"gain": 100, "name": "Breed DNA 100%", "icon": "res://Assets/Items/BreedDNA/BreedDNA_100.png"},
}

static func item_data(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {}).duplicate(true)
