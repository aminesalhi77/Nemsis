extends RefCounted
class_name MutantMoves
## Explicit authored choices only. Legacy Strike/Special damage/mana rules stay
## authoritative; selecting a gene move changes its animation and delivery.
static var _catalog: Dictionary = {}

static func for_fighter(fighter: CharacterStats) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if fighter == null:
		return result
	var key: String = MutantVisuals.resolve(fighter.mutant_id, fighter.sheet_prefix, fighter.character_name)
	if key not in ["Cheester", "CrystallineSovereign", "WolfskinWarden"]:
		return result
	if _catalog.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Data/mutants.json"))
		for entry in data.get("mutants", []):
			_catalog[str(entry["id"])] = entry
	var id: String = str(MutantVisuals.ENTRIES[key]["id"])
	for move in _catalog.get(id, {}).get("gene_attacks", []):
		if str(move.get("status", "")) == "animated":
			result.append((move as Dictionary).duplicate(true))
	return result

static func find(fighter: CharacterStats, move_id: String = "") -> Dictionary:
	var choices: Array[Dictionary] = for_fighter(fighter)
	for move in choices:
		if str(move["id"]) == move_id:
			return move
	return choices[0] if not choices.is_empty() else {}
