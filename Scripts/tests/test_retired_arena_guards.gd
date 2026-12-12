extends SceneTree
## Run manually in Godot on PC; does not load or modify the player's save.
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var old := {"id":"mutant_085", "template_id":"mutant_085", "uid":"old-1", "level":23, "xp":456}
	var live := {"id":"mutant_011", "template_id":"mutant_011", "uid":"live-1"}
	var owned: Array = [old, live]
	var snapshot: Array = owned.duplicate(true)
	check(ArenaSquad.is_retired(old) and not ArenaSquad.is_retired(live), "retired identification")
	check(ArenaSquad.query(owned).size() == 1, "old mutant excluded from battle query")
	var old_uid: Array[String] = ["old-1"]
	var live_uid: Array[String] = ["live-1"]
	check(ArenaSquad.resolve(old_uid, owned).is_empty(), "old mutant excluded from selected squad")
	check(ArenaSquad.confirm(live_uid, owned), "one available owned fighter can start with loaners")
	check(owned == snapshot, "queries do not modify saved owned records")
	var empty: Array = [old]
	var none: Array[String] = []
	check(ArenaSquad.confirm(none, empty), "all-retired save can start with loaners")
	ArenaSquad._uids.clear()
	quit(1 if failures else 0)
