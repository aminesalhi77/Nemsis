extends SceneTree
## Pure rules fixture; not executed here.
const Rules = preload("res://Scripts/UI/BreederRosterRules.gd")

func _initialize() -> void:
	var pyro := {"uid": "a", "name": "Flame", "breed_dna": 100, "genes": ["Pyro", "Mecha"], "rarity": "Rare"}
	var aqua := {"uid": "b", "name": "Wave", "breed_dna": 25, "genes": ["Aqua"], "rarity": "Common"}
	var roster: Array = [pyro, aqua]
	var counts := Rules.uid_counts(roster)
	assert(Rules.eligible(pyro, counts, []))
	assert(not Rules.eligible(pyro, counts, ["a"]))
	assert(not Rules.eligible(aqua, counts, []))
	assert(Rules.dna({}) == 0 and Rules.dna({"breed_dna": 1.5}) == -1)
	assert(Rules.matches(pyro, "FLAM", "Mecha", "Rare", true, counts, []))
	assert(not Rules.matches(pyro, "FLAM", "Aqua", "Rare", false, counts, []))
	assert(not Rules.matches(aqua, "", "All genes", "All rarities", true, counts, []))
	assert(not Rules.eligible(pyro, Rules.uid_counts([pyro, pyro.duplicate(true)]), []))
	var stats := {"level": 8, "hp": 250, "speed": 50, "breed_dna": 60}
	assert(Rules.matches_ranges(stats, {"level_min": "5", "level_max": "9", "hp_min": "200", "speed_max": "50", "dna_min": "60"}))
	assert(not Rules.matches_ranges(stats, {"level_min": "9"}))
	assert(not Rules.matches_ranges(stats, {"dna_min": "90", "dna_max": "20"}))
	assert(not Rules.matches_ranges(stats, {"hp_min": "bad"}))
	assert(Rules.matches_ranges({}, {}) and not Rules.matches_ranges({}, {"hp_min": "1"}))
	assert(Rules.sort_value(stats, "SPEED") == 50 and Rules.sort_value({}, "HP") == -1)
	print("Breeder roster filter fixture passed")
	quit()
