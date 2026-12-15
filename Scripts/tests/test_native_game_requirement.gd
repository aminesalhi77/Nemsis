extends SceneTree
## Offline smoke test when run by the developer in Godot; no save or world loaded.
const Requirement = preload("res://Scripts/World/NativeGameRequirement.gd")

class Incomplete extends RefCounted:
	func sample_ambient_motes(_progress: float, _style: int, _count: int) -> PackedFloat32Array:
		return PackedFloat32Array()

func _initialize() -> void:
	assert(not Requirement.inspect_candidate(null).ok)
	var result: Dictionary = Requirement.inspect_candidate(Incomplete.new())
	assert(not result.ok and result.reason == "missing_method")
	# A locally built, loaded extension should satisfy the complete API.
	if ClassDB.class_exists("NemsisCampaignFX"):
		assert(Requirement.probe().ok)
	print("Native game foundation checks passed")
	quit(0)
