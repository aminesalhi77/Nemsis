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
	# Two habitats of the same gene have independent identities and slots.
	var same_gene: Array = [
		{"habitat_id": "PyroHabitat", "habitat_gene": "Pyro", "current_level": 1, "habitat_slots": ["", "", "", ""]},
		{"habitat_id": "hab_0123456789abcdef0123456789abcdef", "habitat_gene": "Pyro", "current_level": 1, "habitat_slots": ["", "", "", ""]},
	]
	var assigned_a: Dictionary = Assignments.assign(same_gene, same_gene.duplicate(true), roster, "PyroHabitat", "a")
	assert(assigned_a.ok)
	var assigned_b: Dictionary = Assignments.assign(assigned_a.records, assigned_a.records.duplicate(true), roster, "hab_0123456789abcdef0123456789abcdef", "b")
	assert(assigned_b.ok and assigned_b.records[0].habitat_slots[0] == "a" and assigned_b.records[1].habitat_slots[0] == "b")
	assert(not Assignments.assign(assigned_a.records, assigned_a.records.duplicate(true), roster, "hab_0123456789abcdef0123456789abcdef", "a").ok)
	var duplicate_id: Array = same_gene.duplicate(true)
	duplicate_id[1].habitat_id = duplicate_id[0].habitat_id
	assert(Assignments.inspect(duplicate_id, roster).reason == "invalid_habitat_id")
	print("Habitat assignment snapshot fixture passed")
	quit()
