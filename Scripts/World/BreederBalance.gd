extends RefCounted
## Temporary tuning values for the unfinished breeder, not final balance.
## The candidate pool may omit tiers; effective odds then reweight the rest.
const DURATIONS := [300, 900, 1800]
const WEIGHTS := [
	{"Common": 70, "Rare": 25, "Epic": 5, "Legendary": 0},
	{"Common": 55, "Rare": 30, "Epic": 13, "Legendary": 2},
	{"Common": 40, "Rare": 35, "Epic": 20, "Legendary": 5},
]

static func duration(level: int) -> int:
	return DURATIONS[level - 1] if level >= 1 and level <= 3 else -1

static func weights(level: int) -> Dictionary:
	return WEIGHTS[level - 1].duplicate(true) if level >= 1 and level <= 3 else {}
