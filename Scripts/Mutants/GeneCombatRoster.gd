extends RefCounted
class_name GeneCombatRoster
## Preparing the replacement combat system. Does not alter live combat yet.
## Catalog names and ordering are authoritative; never invent missing attacks.

const EXPECTED_ATTACKS: Dictionary = {"common": 1, "rare": 2, "epic": 3, "legendary": 4}
static var _catalog: Dictionary = {}

static func _load_catalog() -> void:
	if not _catalog.is_empty():
		return
	var file := FileAccess.open("res://Data/mutants.json", FileAccess.READ)
	if not file:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		return
	for entry in data.get("mutants", []):
		if entry is Dictionary and not str(entry.get("id", "")).is_empty():
			_catalog[str(entry["id"])] = entry

static func catalog_entry(mutant_id: String) -> Dictionary:
	_load_catalog()
	return (_catalog.get(mutant_id, {}) as Dictionary).duplicate(true)

static func primary_gene(mutant_id: String, fallback_element: String = "") -> String:
	var entry := catalog_entry(mutant_id)
	var genes: Variant = entry.get("genes", [])
	# An explicit first gene wins even when malformed. Never skip to another.
	if genes is Array and not genes.is_empty():
		return GeneMatchups.first_gene(genes)
	return GeneMatchups.normalize(fallback_element)

static func attacks(mutant_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var entry := catalog_entry(mutant_id)
	var entries: Variant = entry.get("gene_attacks", [])
	if not entries is Array:
		return result
	for candidate in entries:
		if not candidate is Dictionary:
			continue
		var move: Dictionary = candidate
		if str(move.get("id", "")).is_empty() or str(move.get("name", "")).is_empty():
			continue
		if GeneMatchups.normalize(str(move.get("gene", ""))).is_empty():
			continue
		result.append(move.duplicate(true))
	return result

static func readiness(mutant_id: String) -> Dictionary:
	var entry := catalog_entry(mutant_id)
	if entry.is_empty():
		return {"ready": false, "expected": 0, "actual": 0, "reason": "unknown_mutant"}
	var expected: int = int(EXPECTED_ATTACKS.get(str(entry.get("rarity", "")).to_lower(), 0))
	var actual: int = attacks(mutant_id).size()
	return {"ready": expected > 0 and actual == expected, "expected": expected, "actual": actual,
		"reason": "" if expected > 0 and actual == expected else "missing_or_invalid_attacks"}

static func find_attack(mutant_id: String, attack_id: String) -> Dictionary:
	for move in attacks(mutant_id):
		if str(move["id"]) == attack_id:
			return move
	return {}

static func preview_damage(mutant_id: String, attack_id: String, base_damage: int, defender_genes: Array) -> Dictionary:
	var move := find_attack(mutant_id, attack_id)
	if move.is_empty():
		return {"valid": false}
	var gene := GeneMatchups.normalize(str(move["gene"]))
	var amount: int = maxi(0, int(move.get("damage", base_damage)))
	return {"valid": true, "gene": gene, "base_damage": amount,
		"multiplier": GeneMatchups.versus_first_gene(gene, defender_genes),
		"damage": GeneMatchups.damage(amount, gene, defender_genes)}
