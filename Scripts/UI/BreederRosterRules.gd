extends RefCounted
## Read-only roster filter helpers for the unfinished breeder menu.
const GENES := ["Pyro", "Terra", "Aqua", "Mecha", "Aether", "Umbra", "Prism"]
const RARITIES := ["Common", "Rare", "Epic", "Legendary"]

static func dna(mutant: Dictionary) -> int:
	var value: Variant = mutant.get("breed_dna", 0)
	if not value is int and not value is float:
		return -1
	var n: float = float(value)
	if not is_finite(n) or n != floor(n) or n < 0 or n > 100:
		return -1
	return int(n)

static func uid_counts(roster: Array) -> Dictionary:
	var counts := {}
	for mutant in roster:
		if mutant is Dictionary and mutant.get("uid") is String and not mutant["uid"].is_empty():
			var uid: String = mutant["uid"]
			counts[uid] = int(counts.get(uid, 0)) + 1
	return counts

static func eligible(mutant: Dictionary, counts: Dictionary, busy: Array) -> bool:
	var uid: Variant = mutant.get("uid")
	return uid is String and not uid.is_empty() and int(counts.get(uid, 0)) == 1 and uid not in busy and dna(mutant) == 100

static func matches(mutant: Dictionary, query: String, gene: String, rarity: String, ready_only: bool, counts: Dictionary, busy: Array) -> bool:
	var name_text: String = str(mutant.get("name", "Mutant"))
	var uid: String = str(mutant.get("uid", ""))
	var q: String = query.strip_edges().to_lower()
	if not q.is_empty() and not name_text.to_lower().contains(q) and not uid.to_lower().contains(q):
		return false
	var genes: Variant = mutant.get("genes", [])
	if gene != "All genes" and (not genes is Array or gene not in genes):
		return false
	if rarity != "All rarities" and str(mutant.get("rarity", "")) != rarity:
		return false
	return not ready_only or eligible(mutant, counts, busy)

## Each range is optional. Reject malformed numbers and inverted ranges rather
## than silently selecting unintended mutants. Missing stats match only when no
## bound is specified; input values and roster data are never modified.
static func matches_ranges(mutant: Dictionary, ranges: Dictionary) -> bool:
	for field in ["level", "hp", "speed", "dna"]:
		var lo: String = str(ranges.get(field + "_min", "")).strip_edges()
		var hi: String = str(ranges.get(field + "_max", "")).strip_edges()
		if lo.is_empty() and hi.is_empty():
			continue
		if (not lo.is_empty() and (not lo.is_valid_int() or int(lo) < 0)) or (not hi.is_empty() and (not hi.is_valid_int() or int(hi) < 0)):
			return false
		if not lo.is_empty() and not hi.is_empty() and int(lo) > int(hi):
			return false
		var raw: Variant = dna(mutant) if field == "dna" else mutant.get(field)
		if not raw is int and not raw is float:
			return false
		var value: float = float(raw)
		if not is_finite(value) or value < 0 or value != floor(value):
			return false
		if (not lo.is_empty() and value < int(lo)) or (not hi.is_empty() and value > int(hi)):
			return false
	return true

static func sort_value(mutant: Dictionary, mode: String) -> float:
	var field: String = {"LEVEL": "level", "HP": "hp", "SPEED": "speed", "DNA": "breed_dna"}.get(mode, "")
	if field.is_empty():
		return -1.0
	var raw: Variant = mutant.get(field, 0 if field == "breed_dna" else null)
	if not raw is int and not raw is float:
		return -1.0
	var value: float = float(raw)
	return value if is_finite(value) and value >= 0 else -1.0
