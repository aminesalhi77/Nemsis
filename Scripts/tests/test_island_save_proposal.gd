extends SceneTree
## Manual test uses synthetic records; never opens or writes a save file.
const Proposal = preload("res://Scripts/World/IslandSaveProposal.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
func _run() -> void:
	var islands: Array = [
		{"id": "a", "origin": Vector2.ZERO, "axis_x": Vector2(32,16), "axis_y": Vector2(-32,16), "size": Vector2i(4,4)},
		{"id": "b", "origin": Vector2(600,0), "axis_x": Vector2(32,16), "axis_y": Vector2(-32,16), "size": Vector2i(2,2)}
	]
	var records: Array = [
		{"building_name": "Mine", "grid_x": 9, "grid_y": -2, "size_x": 2, "size_y": 2, "current_level": 4},
		{"building_name": "Hall", "grid_x": 0, "grid_y": 0, "size_x": 4, "size_y": 4, "current_level": 9}
	]
	var original: Array = records.duplicate(true)
	var result: Dictionary = Proposal.propose(records, islands)
	check(result["complete"] and result["proposals"].size() == 2, "complete proposal includes both records")
	check(result["proposals"][0]["island_id"] == "b" and result["proposals"][1]["island_id"] == "a", "larger building assigned first")
	check(records == original, "proposal does not mutate save records")
	check(result == Proposal.propose(records, islands), "proposal is deterministic")
	var missing: Array = [{"building_name": "Mine", "grid_x": 0, "grid_y": 0}]
	var bad: Dictionary = Proposal.propose(missing, islands)
	check(not bad["complete"] and bad["proposals"].is_empty(), "missing size fails closed")
	var overcrowded: Array = records.duplicate(true)
	overcrowded.append(records[1].duplicate(true))
	var full: Dictionary = Proposal.propose(overcrowded, islands)
	check(not full["complete"] and full["proposals"].is_empty(), "no partial migration on space failure")
	var restricted: Dictionary = islands[0].duplicate(true)
	restricted["allowed_cells"] = {Vector2i(0, 0): true}
	var masked_result: Dictionary = Proposal.propose([records[1]], [restricted])
	check(not masked_result["complete"] and masked_result["proposals"].is_empty(), "proposal respects per-island masks")
	var duplicate: Array = [islands[0], islands[0]]
	check(not Proposal.propose(records, duplicate)["complete"], "invalid island layout fails closed")
	quit(1 if failures else 0)
