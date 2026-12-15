extends RefCounted
## Provisional campaign-only mitigation arithmetic. Pure; caller commits once.
static func resolve(raw_damage: int, defense_up: bool, shield: int) -> Dictionary:
	var damage: int = maxi(0, raw_damage)
	if defense_up:
		damage = maxi(0, int(round(float(damage) * 0.75)))
	var before: int = maxi(0, shield)
	var absorbed: int = mini(before, damage)
	return {"damage": damage - absorbed, "absorbed": absorbed,
		"shield": before - absorbed, "shield_broken": before > 0 and before == absorbed}
