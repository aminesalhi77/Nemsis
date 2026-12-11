extends RefCounted
class_name MutantMoves
## Authored attacks are selected by stable mutant ID, not by visual identity.
## Older catalog entries without authored moves retain a single fallback attack.

static func for_fighter(fighter: CharacterStats) -> Array[Dictionary]:
	if fighter == null:
		return []
	var moves: Array[Dictionary] = GeneCombatRoster.attacks(fighter.mutant_id)
	if not moves.is_empty():
		return moves
	var gene: String = GeneCombatRoster.primary_gene(fighter.mutant_id, _element_gene(fighter.element))
	return [{"id": "legacy_attack", "name": "Attack", "gene": gene,
		"animation": "", "delivery": fighter.attack_type.to_lower()}]

static func _element_gene(element: CharacterStats.Element) -> String:
	match element:
		CharacterStats.Element.FIRE: return "Pyro"
		CharacterStats.Element.WATER: return "Aqua"
		CharacterStats.Element.EARTH: return "Terra"
		CharacterStats.Element.AETHER: return "Aether"
		CharacterStats.Element.UMBRA: return "Umbra"
		CharacterStats.Element.MECHA: return "Mecha"
		CharacterStats.Element.PRISM: return "Prism"
		_: return ""

static func first_gene(fighter: CharacterStats) -> String:
	if fighter == null:
		return ""
	if not fighter.genes.is_empty():
		return GeneMatchups.first_gene(fighter.genes)
	return GeneCombatRoster.primary_gene(fighter.mutant_id, _element_gene(fighter.element))

static func find(fighter: CharacterStats, move_id: String = "") -> Dictionary:
	var choices: Array[Dictionary] = for_fighter(fighter)
	for move in choices:
		if str(move.get("id", "")) == move_id:
			return move
	return choices[0] if not choices.is_empty() else {}
