extends Building
## Provisional base gold per economy tick by level. GameManager's current
## default tick interval is five seconds; existing generation multipliers and
## mine/vault storage limits still apply.
const GOLD_PER_TICK: Array[int] = [25, 40, 60, 85, 115, 150, 190, 235, 285, 340]

func get_income_per_tick() -> int:
	# Read from the level, not the historical serialized income. Old mines and
	# newly upgraded mines therefore use the same curve; other save fields and
	# all other building types remain under Building's existing implementation.
	var index: int = clampi(current_level - 1, 0, GOLD_PER_TICK.size() - 1)
	return GOLD_PER_TICK[index]
