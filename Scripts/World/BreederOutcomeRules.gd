extends RefCounted
## Isolated selection policy. Explicit eligible IDs and integer rarity weights
## come from the caller. This does not choose odds or draw random numbers.
## A candidate shares at least one gene with either parent. No new procedural
## mutant is invented; results identify existing larva-compatible catalog entries.
const GENES := ["Pyro", "Terra", "Aqua", "Mecha", "Aether", "Umbra", "Prism"]
const RARITIES := ["Common", "Rare", "Epic", "Legendary"]
const MAX_WEIGHT := 1000000

static func _valid_genes(value: Variant) -> bool:
	if not value is Array or value.is_empty():
		return false
	for gene in value:
		if not gene is String or gene not in GENES:
			return false
	return true

static func candidates(first: Dictionary, second: Dictionary, catalog: Dictionary, eligible_ids: Array) -> Dictionary:
	var first_genes: Variant = first.get("genes")
	var second_genes: Variant = second.get("genes")
	if not _valid_genes(first_genes) or not _valid_genes(second_genes):
		return {"ok": false, "reason": "invalid_parent_genes"}
	var buckets := {"Common": [], "Rare": [], "Epic": [], "Legendary": []}
	var seen := {}
	for id_value in eligible_ids:
		if not id_value is String or id_value.is_empty() or seen.has(id_value):
			continue
		seen[id_value] = true
		var template: Variant = catalog.get(id_value)
		if not template is Dictionary or template.get("id") != id_value:
			continue
		var rarity: Variant = template.get("rarity")
		var genes: Variant = template.get("genes")
		if not rarity is String or rarity not in RARITIES or not _valid_genes(genes):
			continue
		for gene in genes:
			if gene in first_genes or gene in second_genes:
				buckets[rarity].append(id_value)
				break
	for rarity in RARITIES:
		buckets[rarity].sort()
	return {"ok": true, "buckets": buckets}

## Weights are conditioned on rarities with at least one candidate. UI must
## disclose effective odds; otherwise an empty tier could mislead the player.
static func effective_weights(buckets: Dictionary, weights: Dictionary) -> Dictionary:
	var effective := {}
	var total := 0
	for rarity in RARITIES:
		var bucket: Variant = buckets.get(rarity)
		var weight: Variant = weights.get(rarity)
		if not bucket is Array or not weight is int or weight < 0 or weight > MAX_WEIGHT:
			return {"ok": false, "reason": "invalid_weights_or_candidates"}
		var active: int = weight if not bucket.is_empty() else 0
		effective[rarity] = active
		total += active
	if total <= 0:
		return {"ok": false, "reason": "no_weighted_candidates"}
	return {"ok": true, "weights": effective, "total": total}

## Call with independently drawn uniform integer rolls after building buckets.
## candidate_roll must already be in range for the selected bucket. Keeping
## randomness outside lets the live controller choose an unbiased RNG and save
## the selected result exactly once at start.
static func select(buckets: Dictionary, weights: Dictionary, rarity_roll: int, candidate_roll: int) -> Dictionary:
	var calculated: Dictionary = effective_weights(buckets, weights)
	if not calculated.ok:
		return calculated
	if rarity_roll < 0 or rarity_roll >= calculated.total:
		return {"ok": false, "reason": "invalid_rarity_roll"}
	var remaining := rarity_roll
	for rarity in RARITIES:
		var weight: int = calculated.weights[rarity]
		if remaining < weight:
			var bucket: Array = buckets[rarity]
			if candidate_roll < 0 or candidate_roll >= bucket.size():
				return {"ok": false, "reason": "invalid_candidate_roll"}
			return {"ok": true, "id": bucket[candidate_roll], "rarity": rarity, "effective_weights": calculated.weights, "total": calculated.total}
		remaining -= weight
	return {"ok": false, "reason": "invalid_rarity_roll"}
