extends RefCounted
## Copy-only result proposal. Amounts above level five and XP are provisional.
## Caller supplies a loss roll per owned UID and commits the roster once.
const Rules = preload("res://Scripts/World/BreedDnaRules.gd")
const Roster = preload("res://Scripts/UI/BreederRosterRules.gd")
const HIGH_LEVEL_WIN_DNA := 10
const WIN_XP := 40

static func propose(roster: Array, team_uids: Array, busy: Array, won: bool, loss_rolls: Dictionary, max_level: int) -> Dictionary:
	if max_level < 1:
		return {"ok": false, "reason": "invalid_max_level"}
	var copy: Array = roster.duplicate(true)
	var counts: Dictionary = Roster.uid_counts(copy)
	var seen := {}
	var awarded := 0
	var dna_awarded := 0
	var xp_awarded := 0
	var leveled: Array = []
	for value in team_uids:
		if not value is String or value.is_empty() or seen.has(value):
			continue
		seen[value] = true
		if int(counts.get(value, 0)) != 1:
			continue # Loaners and ambiguous identities must never receive rewards.
		var index := -1
		for i in range(copy.size()):
			if copy[i] is Dictionary and copy[i].get("uid") == value:
				index = i
				break
		if index < 0:
			continue
		var mutant: Dictionary = copy[index]
		var level: int = int(mutant.get("level", 1))
		var dna: int = Roster.dna(mutant)
		if level < 1 or level > max_level or dna < 0:
			return {"ok": false, "reason": "invalid_mutant"}
		if value not in busy:
			var gain: int = Rules.battle_gain(level, won, HIGH_LEVEL_WIN_DNA, int(loss_rolls.get(value, 0)))
			if gain < 0:
				return {"ok": false, "reason": "invalid_roll"}
			mutant["breed_dna"] = Rules.add_gain(dna, gain)
			dna_awarded += 1
		if won and level < max_level:
			xp_awarded += 1
			var xp: int = maxi(0, int(mutant.get("xp", 0))) + WIN_XP
			var before: int = level
			while level < max_level and xp >= 100 * level:
				xp -= 100 * level
				level += 1
			var gained: int = level - before
			mutant["xp"] = xp
			if gained > 0:
				mutant["level"] = level
				mutant["hp"] = int(mutant.get("hp", 200)) + 16 * gained
				mutant["attack"] = int(mutant.get("attack", 30)) + 4 * gained
				mutant["defense"] = int(mutant.get("defense", 10)) + gained
				mutant["speed"] = int(mutant.get("speed", 50)) + 2 * gained
				leveled.append(value)
		awarded += 1
	return {"ok": true, "roster": copy, "awarded": awarded, "dna_awarded": dna_awarded, "xp_awarded": xp_awarded, "leveled": leveled}
