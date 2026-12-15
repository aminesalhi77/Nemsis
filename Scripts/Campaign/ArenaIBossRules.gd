extends RefCounted
## Campaign-only, deterministic boss passives. Values are provisional until
## tested; none changes gene matchup calculations or ordinary arena bosses.
const ORDER := ["second_wind", "rekindle", "fury"]
const EXTRA := ["bastion", "bulwark", "concussion"]

static func for_level(level: int) -> String:
	if level < 5 or level > 100 or level % 5 != 0:
		return ""
	# Introduce new mechanics only on three explicitly identified boss nodes;
	# all other nodes keep their previous passive assignment.
	match level:
		20: return "bastion"
		25: return "bulwark"
		30: return "concussion"
	return ORDER[(level / 5 - 1) % ORDER.size()]

static func description(ability: String) -> String:
	match ability:
		"second_wind": return "SECOND WIND · Once at or below half HP, recover 25% max HP at the start of its turn."
		"rekindle": return "REKINDLE · Every third turn, recover 10% max HP."
		"fury": return "FURY · Once at or below half HP, gain 25% attack for the rest of the wave."
		"bastion": return "BASTION · At or below half HP, gain a shield equal to 25% of max HP once per wave."
		"bulwark": return "BULWARK · At or below half HP, reduce incoming attack damage by 25% for the rest of the wave."
		"concussion": return "CONCUSSION · Every third boss turn, its attack stuns a surviving target for one turn if HP damage gets through."
		_: return ""

## Called once per actual boss turn after damaging statuses and freeze. Never
## revive a defeated unit. Boss state belongs to its fresh CharacterStats object.
static func on_turn(fighter: CharacterStats) -> Dictionary:
	if not fighter or not fighter.is_alive() or not fighter.is_boss or fighter.campaign_boss_passive not in ORDER + EXTRA:
		return {}
	fighter.campaign_boss_turns += 1
	var ability: String = fighter.campaign_boss_passive
	match ability:
		"second_wind":
			if not fighter.campaign_boss_triggered and fighter.current_health * 2 <= fighter.max_health:
				fighter.campaign_boss_triggered = true
				var amount: int = mini(fighter.max_health - fighter.current_health, maxi(1, int(round(fighter.max_health * 0.25))))
				fighter.current_health += amount
				return {"name": "SECOND WIND", "healed": amount}
		"rekindle":
			if fighter.campaign_boss_turns % 3 == 0 and fighter.current_health < fighter.max_health:
				var amount: int = mini(fighter.max_health - fighter.current_health, maxi(1, int(round(fighter.max_health * 0.10))))
				fighter.current_health += amount
				return {"name": "REKINDLE", "healed": amount}
		"fury":
			if not fighter.campaign_boss_triggered and fighter.current_health * 2 <= fighter.max_health:
				fighter.campaign_boss_triggered = true
				fighter.attack += maxi(1, int(round(fighter.attack * 0.25)))
				return {"name": "FURY", "attack_up": true}
		"bastion":
			if not fighter.campaign_boss_triggered and fighter.current_health * 2 <= fighter.max_health:
				fighter.campaign_boss_triggered = true
				fighter.shield_points = maxi(1, int(round(fighter.max_health * 0.25)))
				return {"name": "BASTION", "shield_formed": true}
		"bulwark":
			if not fighter.campaign_boss_triggered and fighter.current_health * 2 <= fighter.max_health:
				fighter.campaign_boss_triggered = true
				fighter.defense_buff_active = true
				return {"name": "BULWARK", "defense_buff_applied": true}
	return {}
