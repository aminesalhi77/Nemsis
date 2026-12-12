extends RefCounted
class_name ArenaSquad
## Owned-instance squad preferences and pure pre-battle queries. No stat writes,
## ownership grants, balancing, costs, save migration or named-mutant shortcuts.
const CAPACITY: int = 3
# Retired catalog IDs stay in old saves but cannot be chosen for battle.
const RETIRED_IDS: Array[String] = ["mutant_085", "mutant_086", "mutant_006", "mutant_012", "mutant_061", "mutant_093", "mutant_057", "mutant_044", "mutant_010"]
const GENES: Array[String] = ["Pyro", "Aqua", "Terra", "Aether", "Umbra", "Mecha", "Prism"]
const RARITIES: Array[String] = ["Common", "Rare", "Epic", "Legendary"]
const SORTS: Array[String] = ["Level", "HP", "Attack", "Defense", "Speed", "Rarity", "Name"]
static var _uids: Array[String] = []

static func is_retired(mutant: Dictionary) -> bool:
	return str(mutant.get("template_id", mutant.get("id", ""))) in RETIRED_IDS

static func resolve(uids: Array[String], owned: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen: Array[String] = []
	for uid in uids:
		if uid.is_empty() or seen.has(uid): continue
		for mutant in owned:
			if mutant is Dictionary and not is_retired(mutant) and str(mutant.get("uid", "")) == uid:
				result.append(mutant.duplicate(true))
				seen.append(uid)
				break
	return result

static func selected(owned: Array) -> Array[String]:
	var valid: Array[String] = []
	for mutant in resolve(_uids, owned): valid.append(str(mutant["uid"]))
	_uids = valid
	return _uids.duplicate()

static func confirm(uids: Array[String], owned: Array) -> bool:
	var required: int = mini(CAPACITY, query(owned).size())
	if uids.size() != required or resolve(uids, owned).size() != required: return false
	_uids = uids.duplicate()
	return true

static func toggle(uid: String, owned: Array) -> bool:
	selected(owned)
	if _uids.has(uid):
		_uids.erase(uid)
		return true
	if uid.is_empty() or _uids.size() >= CAPACITY: return false
	var query: Array[String] = [uid]
	if resolve(query, owned).is_empty(): return false
	_uids.append(uid)
	return true

static func prioritize(owned: Array[Dictionary]) -> Array[Dictionary]:
	var chosen: Array[String] = selected(owned)
	var result: Array[Dictionary] = resolve(chosen, owned)
	for mutant in owned:
		if not is_retired(mutant) and not chosen.has(str(mutant.get("uid", ""))): result.append(mutant.duplicate(true))
	return result

static func genes(mutant: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for gene in mutant.get("genes", []):
		if str(gene) in GENES and not result.has(str(gene)): result.append(str(gene))
	if result.is_empty():
		var primary: String = str(mutant.get("element", ""))
		primary = {"Fire":"Pyro", "Water":"Aqua", "Earth":"Terra", "Pyroclast":"Pyro", "Aquatic":"Aqua", "Gaia":"Terra", "Mechatron":"Mecha"}.get(primary, primary)
		if primary in GENES: result.append(primary)
	return result

static func query(owned: Array, gene: String = "", rarity: String = "", attack_type: String = "", sort_by: String = "Level", search: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mutant in owned:
		if mutant is not Dictionary or is_retired(mutant) or str(mutant.get("uid", "")).is_empty(): continue
		if not gene.is_empty() and not genes(mutant).has(gene): continue
		if not rarity.is_empty() and str(mutant.get("rarity", "")) != rarity: continue
		if not attack_type.is_empty() and str(mutant.get("attack_type", "")).to_lower() != attack_type.to_lower(): continue
		if not search.strip_edges().is_empty() and not str(mutant.get("name", "")).to_lower().contains(search.strip_edges().to_lower()): continue
		result.append(mutant.duplicate(true))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if sort_by != "Name":
			var av: int = _sort_value(a, sort_by)
			var bv: int = _sort_value(b, sort_by)
			if av != bv: return av > bv
		var an: String = str(a.get("name", "")).to_lower()
		var bn: String = str(b.get("name", "")).to_lower()
		if an != bn: return an < bn
		return str(a.get("uid", "")) < str(b.get("uid", ""))
	)
	return result

static func _sort_value(mutant: Dictionary, sort_by: String) -> int:
	if sort_by == "Rarity": return RARITIES.find(str(mutant.get("rarity", "")))
	var field: String = {"Level":"level", "HP":"hp", "Attack":"attack", "Defense":"defense", "Speed":"speed"}.get(sort_by, "level")
	return int(mutant.get(field, 1 if field == "level" else 0))

static func auto_fill(draft: Array[String], owned: Array) -> Array[String]:
	var result: Array[String] = []
	for mutant in resolve(draft, owned):
		if result.size() < CAPACITY: result.append(str(mutant["uid"]))
	# Fill from ALL owned mutants, not just the current filtered page. Existing
	# picks keep their order; no stronger candidate silently replaces a choice.
	for mutant in query(owned):
		var uid: String = str(mutant["uid"])
		if not result.has(uid) and result.size() < CAPACITY: result.append(uid)
	return result
