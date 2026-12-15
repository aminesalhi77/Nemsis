extends SceneTree
## Optional Godot smoke test; no save or UI access.
const Mitigation = preload("res://Scripts/Campaign/CombatMitigation.gd")
const BossRules = preload("res://Scripts/Campaign/ArenaIBossRules.gd")

func _initialize() -> void:
	assert(Mitigation.resolve(100, false, 0).damage == 100)
	var partial := Mitigation.resolve(100, false, 150)
	assert(partial.damage == 0 and partial.absorbed == 100 and partial.shield == 50 and not partial.shield_broken)
	var broken := Mitigation.resolve(100, false, 40)
	assert(broken.damage == 60 and broken.shield == 0 and broken.shield_broken)
	assert(Mitigation.resolve(100, true, 20).damage == 55)
	assert(not Mitigation.resolve(0, false, 0).shield_broken)
	assert(BossRules.for_level(20) == "bastion" and BossRules.for_level(25) == "bulwark")
	assert(BossRules.for_level(30) == "concussion" and BossRules.for_level(35) == "second_wind")
	var fighter := CharacterStats.new()
	fighter.is_boss = true
	fighter.max_health = 100
	fighter.current_health = 50
	fighter.campaign_boss_passive = "bastion"
	assert(BossRules.on_turn(fighter).get("shield_formed", false))
	assert(fighter.shield_points == 25 and BossRules.on_turn(fighter).is_empty())
	fighter.clear_status_effects()
	assert(fighter.shield_points == 0 and not fighter.defense_buff_active and fighter.stun_turns == 0)
	print("Campaign mitigation checks passed")
	quit(0)
