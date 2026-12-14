extends SceneTree
## Isolated foundation checks for a disposable local Godot project session.
## These do not load the game scene or write user saves.
const Catalog = preload("res://Scripts/Campaign/ArenaICatalog.gd")
const WaveRun = preload("res://Scripts/Campaign/ArenaIWaveRun.gd")
const Rewards = preload("res://Scripts/Campaign/ArenaIRewards.gd")
const Encounter = preload("res://Scripts/Campaign/ArenaIEncounter.gd")
const BossRules = preload("res://Scripts/Campaign/ArenaIBossRules.gd")

func _initialize() -> void:
	_test_catalog()
	_test_waves()
	_test_rewards()
	_test_encounter()
	_test_boss_passives()
	print("Arena I foundation checks passed")
	quit()

func _test_catalog() -> void:
	var loaded := Catalog.load_catalog()
	assert(loaded.ok and loaded.data.levels.size() == 100)
	var compositions := {}
	var gold_before := 0
	var xp_before := 0
	var boss_count := 0
	for level in loaded.data.levels:
		if level.boss:
			boss_count += 1
		var composition := JSON.stringify(level.waves)
		assert(not compositions.has(composition))
		compositions[composition] = true
		var first_gold := 0
		var first_xp := 0
		for reward in level.first_clear_rewards:
			if reward.type == "gold":
				first_gold += int(reward.amount)
			elif reward.type == "mutant_xp":
				first_xp += int(reward.amount)
		assert(first_gold >= gold_before and first_xp >= xp_before)
		assert(first_gold > 0 and first_xp > 0)
		gold_before = first_gold
		xp_before = first_xp
	assert(boss_count == 20)

func _test_waves() -> void:
	var run := WaveRun.new()
	var waves := [{"enemies": ["a", "b"]}, {"enemies": ["b", "c"]}]
	var squad := {"one": {"hp": 100, "max_hp": 100}, "two": {"hp": 75, "max_hp": 75}}
	assert(not run.begin([], squad).ok)
	assert(not run.begin([{"enemies": ["a"]}], squad).ok)
	assert(not run.begin(waves, {"one": {"hp": 101, "max_hp": 100}}).ok)
	assert(run.begin(waves, squad).ok)
	assert(not run.begin(waves, squad).ok)
	assert(not run.finish_wave(0, true, {"one": 20}).ok)
	assert(not run.finish_wave(0, true, {"one": 101, "two": 75}).ok)
	waves[1].enemies[0] = "mutated"
	var next := run.finish_wave(0, true, {"one": 33, "two": 0})
	assert(next.ok and next.state == "next_wave")
	assert(next.wave.enemies[0] == "b" and next.health.one == 33 and next.health.two == 0)
	assert(not run.finish_wave(0, true, {"one": 33, "two": 0}).ok)
	assert(not run.finish_wave(1, true, {"one": 33, "two": 1}).ok)
	assert(not run.finish_wave(1, true, {"one": 0, "two": 0}).ok)
	assert(run.finish_wave(1, true, {"one": 1, "two": 0}).state == "victory")
	assert(not run.finish_wave(1, true, {"one": 1, "two": 0}).ok)
	var solo := WaveRun.new()
	assert(solo.begin([{"enemies": ["a", "b"]}, {"enemies": ["b", "c"]}], {"one": {"hp": 10, "max_hp": 10}}).ok)
	assert(solo.finish_wave(0, true, {"one": 3}).state == "next_wave")
	assert(solo.finish_wave(1, true, {"one": 1}).state == "victory")
	var loss := WaveRun.new()
	assert(loss.begin([{"enemies": ["a", "b"]}], {"one": {"hp": 10, "max_hp": 10}}).ok)
	assert(loss.finish_wave(0, false, {"one": 0}).state == "defeated")
	assert(not loss.current_wave().ok)

func _test_rewards() -> void:
	var level := {"level": 1, "first_clear_rewards": [{"type": "gold", "amount": 100}, {"type": "mutant_xp", "amount": 100}, {"type": "larva", "mutant_id": "a", "amount": 1}, {"type": "item", "item_id": "breed_dna_10", "amount": 1}], "repeat_rewards": [{"type": "gold", "amount": 20}]}
	var roster := [{"uid": "one", "level": 1, "xp": 0, "hp": 200, "attack": 30, "defense": 10, "speed": 50}]
	var inventory := {}
	var catalog := {"a": {"name": "A"}}
	var result := Rewards.propose(level, 0, 10, inventory, roster, ["one"], catalog, 50)
	assert(result.ok and result.gold == 110 and result.highest_cleared == 1)
	assert(result.inventory["larva:a"] == 1 and result.inventory.breed_dna_10 == 1)
	assert(result.roster[0].level == 2 and result.roster[0].hp == 216)
	assert(roster[0].level == 1 and inventory.is_empty())
	var replay := Rewards.propose(level, 1, result.gold, result.inventory, result.roster, ["one"], catalog, 50)
	assert(replay.ok and replay.already_cleared and replay.gold == 130 and replay.inventory["larva:a"] == 1)
	assert(not Rewards.propose({"level": 3}, 0, 0, {}, roster, ["one"], catalog, 50).ok)
	assert(not Rewards.propose(level, 0, 0, {}, roster, ["one", "one"], catalog, 50).ok)
	var with_building := level.duplicate(true)
	with_building.first_clear_rewards.append({"type": "building", "building_id": "GoldMine", "amount": 1})
	var building_reward := Rewards.propose(with_building, 0, 0, {}, roster, ["one"], catalog, 50)
	assert(building_reward.ok and building_reward.inventory["building:GoldMine"] == 1)
	var bad := level.duplicate(true)
	bad.first_clear_rewards.append({"type": "building", "amount": 1})
	assert(not Rewards.propose(bad, 0, 0, {}, roster, ["one"], catalog, 50).ok)
	assert(roster[0].level == 1 and inventory.is_empty())

func _test_encounter() -> void:
	var catalog := {
		"a": {"id": "a", "name": "A", "hp": 100, "attack": 20, "defense": 5, "speed": 10},
		"b": {"id": "b", "name": "B", "hp": 200, "attack": 30, "defense": 5, "speed": 10},
	}
	var level := {"recommended_level": 2, "waves": [{"enemies": ["a", "b"], "boss_slot": 1}]}
	var draft := Encounter.build(level, 0, catalog)
	assert(draft.ok and draft.enemies.size() == 2)
	assert(draft.enemies[0].hp == 112 and not draft.enemies[0].is_boss)
	assert(draft.enemies[1].is_boss and draft.enemies[1].hp == 382)
	assert(catalog.b.hp == 200 and not catalog.b.has("is_boss"))
	assert(not Encounter.build(level, 1, catalog).ok)
	assert(not Encounter.build(level, 0, {"a": catalog.a}).ok)

func _test_boss_passives() -> void:
	assert(BossRules.for_level(5) == "second_wind")
	assert(BossRules.for_level(10) == "rekindle")
	assert(BossRules.for_level(15) == "fury")
	assert(BossRules.for_level(6) == "")
	var boss := CharacterStats.new()
	boss.is_boss = true
	boss.max_health = 100
	boss.current_health = 50
	boss.campaign_boss_passive = "second_wind"
	assert(BossRules.on_turn(boss).healed == 25 and boss.current_health == 75)
	boss.current_health = 30
	assert(BossRules.on_turn(boss).is_empty() and boss.current_health == 30)
	boss.current_health = 0
	assert(BossRules.on_turn(boss).is_empty() and boss.current_health == 0)
	var normal := CharacterStats.new()
	normal.is_boss = true
	normal.max_health = 100
	normal.current_health = 50
	assert(BossRules.on_turn(normal).is_empty())
	var fury := CharacterStats.new()
	fury.is_boss = true
	fury.max_health = 100
	fury.current_health = 50
	fury.attack = 40
	fury.campaign_boss_passive = "fury"
	assert(BossRules.on_turn(fury).attack_up and fury.attack == 50)
	assert(BossRules.on_turn(fury).is_empty() and fury.attack == 50)
	var rekindle := CharacterStats.new()
	rekindle.is_boss = true
	rekindle.max_health = 100
	rekindle.current_health = 50
	rekindle.campaign_boss_passive = "rekindle"
	assert(BossRules.on_turn(rekindle).is_empty())
	assert(BossRules.on_turn(rekindle).is_empty())
	assert(BossRules.on_turn(rekindle).healed == 10 and rekindle.current_health == 60)
