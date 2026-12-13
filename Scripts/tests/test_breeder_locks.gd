extends SceneTree
## Pure fixture only; not executed without Godot.
const Locks = preload("res://Scripts/World/BreederLocks.gd")
func _initialize() -> void:
	var job := {"parent_uids": ["a", "b"], "started_at": 1000, "duration": 60, "outcome_id": "child"}
	var data := [{"building_name": "GoldMine"}, {"building_name": "Breeder", "breeding_state": job}]
	var result := Locks.inspect(data)
	assert(result.ok and "a" in result.uids and "b" in result.uids and "c" not in result.uids)
	# Finished-but-unclaimed jobs still lock both parents.
	assert(Locks.inspect([{"building_name": "Breeder", "breeding_state": job}]).uids.size() == 2)
	assert(Locks.inspect([{"building_name": "Breeder"}]).uids.is_empty())
	assert(not Locks.inspect([{"building_name": "Breeder", "breeding_state": null}]).ok)
	assert(not Locks.inspect([{"breeding_state": {"parent_uids": ["a"]}}]).ok)
	assert(not Locks.inspect([{"breeding_state": job}, {"breeding_state": job}]).ok)
	print("Breeder lock fixture passed")
	quit()
