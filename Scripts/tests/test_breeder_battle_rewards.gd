extends SceneTree
const Rewards = preload("res://Scripts/World/BreederBattleRewards.gd")

func _initialize() -> void:
	var roster := [
		{"uid": "young", "level": 1, "xp": 60, "breed_dna": 0},
		{"uid": "old", "level": 8, "xp": 0, "breed_dna": 40},
		{"uid": "busy", "level": 1, "xp": 0, "breed_dna": 100},
	]
	var win: Dictionary = Rewards.propose(roster, ["young", "old", "busy", "loaner", "young"], ["busy"], true, {}, 50)
	assert(win.ok and win.awarded == 3 and win.dna_awarded == 2 and win.xp_awarded == 3)
	assert(win.roster[0].breed_dna == 100 and win.roster[0].level == 2 and win.roster[0].xp == 0)
	assert(win.roster[1].breed_dna == 50 and win.roster[2].breed_dna == 100)
	assert(roster[0].breed_dna == 0 and roster[0].level == 1)
	var loss: Dictionary = Rewards.propose(roster, ["young", "busy"], ["busy"], false, {"young": 7}, 50)
	assert(loss.ok and loss.dna_awarded == 1 and loss.xp_awarded == 0 and loss.roster[0].breed_dna == 7 and loss.roster[0].xp == 60 and loss.roster[2].breed_dna == 100)
	assert(not Rewards.propose(roster, ["young"], [], false, {"young": 11}, 50).ok)
	var duplicate := roster.duplicate(true)
	duplicate.append(roster[0].duplicate(true))
	assert(Rewards.propose(duplicate, ["young"], [], true, {}, 50).awarded == 0)
	quit()
