extends SceneTree
## Pure snapshot fixture. No real saves or live game state are touched.
const Assignments = preload("res://Scripts/World/MutantHabitatAssignments.gd")

func _initialize() -> void:
	var roster: Array = [
		{"uid": "a", "genes": ["Pyro", "Terra"]},
		{"uid": "b", "genes": ["Pyro"]},
		{"uid": "c", "genes": ["Aqua"]},
	]
	var records: Array = [
		{"scene_path": "legacy", "extra": {"keep": [1, 2]}},
		{"habitat_id": "h1", "habitat_gene": "Pyro", "current_level": 1, "habitat_slots": ["", "", "", ""], "future": {"preserve": true}},
		{"habitat_id": "h2", "habitat_gene": "Terra", "current_level": 2.0, "habitat_slots": ["", "", "", ""]},
	]
	var snapshot: Array = records.duplicate(true)
	var first: Dictionary = Assignments.assign(records, snapshot, roster, "h1", "a")
	assert(first.ok and first.corner == 0)
	assert(records == snapshot)
	assert(first.records[0] == records[0] and first.records[1].future.preserve)
	assert(not Assignments.assign(first.records, first.records.duplicate(true), roster, "h2", "a").ok)
	assert(not Assignments.assign(records, snapshot, roster, "h1", "c").ok)
	var changed: Array = records.duplicate(true)
	changed[0].extra.keep.append(3)
	assert(Assignments.assign(changed, snapshot, roster, "h1", "a").reason == "stale_snapshot")
	var removed: Dictionary = Assignments.remove(first.records, first.records.duplicate(true), roster, "h1", 0)
	assert(removed.ok and removed.records[1].habitat_slots == ["", "", "", ""])
	assert(first.records[1].habitat_slots == ["a", "", "", ""])
	var broken: Array = first.records.duplicate(true)
	broken[2].habitat_slots[0] = "a"
	assert(Assignments.inspect(broken, roster).reason == "duplicate_assignment")
	assert(not Assignments.inspect(first.records, []).ok)
	assert(not Assignments.inspect(first.records, roster + [roster[0].duplicate(true)]).ok)
	broken = records.duplicate(true)
	broken[1].erase("habitat_id")
	assert(not Assignments.inspect(broken, roster).ok)
	print("Habitat assignment snapshot fixture passed")
	quit()
