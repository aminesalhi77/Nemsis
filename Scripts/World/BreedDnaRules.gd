extends RefCounted
## Pure rules only. No inventory, combat, save or station wiring is active yet.
## Higher-level win gain and loss roll are provided by the caller; their
## economy/roll policy must be approved before connecting to live gameplay.
const ITEM_GAINS := [1, 10, 50, 100]
const FULL := 100

static func battle_gain(mutant_level: int, won: bool, higher_level_win_gain: int, loss_roll: int) -> int:
	if mutant_level < 1:
		return -1
	if won:
		if mutant_level <= 5:
			return FULL
		if higher_level_win_gain < 1 or higher_level_win_gain > FULL:
			return -1
		return higher_level_win_gain
	if loss_roll < 1 or loss_roll > 10:
		return -1
	return loss_roll

static func add_gain(current: int, gain: int) -> int:
	if current < 0 or current > FULL or gain < 0 or gain > FULL:
		return -1
	return mini(FULL, current + gain)

static func item_gain(current: int, amount: int) -> int:
	if amount not in ITEM_GAINS:
		return -1
	return add_gain(current, amount)

static func can_begin(first_uid: String, second_uid: String, first_dna: int, second_dna: int, first_busy: bool, second_busy: bool) -> bool:
	return not first_uid.is_empty() and not second_uid.is_empty() and first_uid != second_uid and first_dna == FULL and second_dna == FULL and not first_busy and not second_busy

## Both parents began at 100. Round the elapsed fraction up to a whole
## percentage point so any positive elapsed time has a cost. At completion,
## cancellation is rejected: the caller must award/claim the larva instead.
static func cancel_remaining(elapsed_seconds: float, duration_seconds: float) -> int:
	if not is_finite(elapsed_seconds) or not is_finite(duration_seconds) or elapsed_seconds < 0.0 or duration_seconds <= 0.0 or elapsed_seconds >= duration_seconds:
		return -1
	var spent: int = ceili(FULL * elapsed_seconds / duration_seconds)
	return FULL - clampi(spent, 0, FULL)
