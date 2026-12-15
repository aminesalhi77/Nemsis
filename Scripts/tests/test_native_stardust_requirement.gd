extends SceneTree
## Optional capability smoke test. Does not load a world or touch a save.
const Requirement = preload("res://Scripts/World/NativeStardustRequirement.gd")

class Complete extends RefCounted:
	func sample_ambient_motes(_progress: float, _style: int, count: int) -> PackedFloat32Array:
		var result := PackedFloat32Array()
		result.resize(count * 4)
		return result
	func sample_ambient_details(_progress: float, _style: int, count: int) -> PackedFloat32Array:
		var result := PackedFloat32Array()
		result.resize(count * 4)
		return result

class MissingDetails extends RefCounted:
	func sample_ambient_motes(_progress: float, _style: int, count: int) -> PackedFloat32Array:
		var result := PackedFloat32Array()
		result.resize(count * 4)
		return result

class Broken extends RefCounted:
	func sample_ambient_motes(_progress: float, _style: int, _count: int) -> PackedFloat32Array:
		return PackedFloat32Array([NAN])
	func sample_ambient_details(_progress: float, _style: int, _count: int) -> PackedFloat32Array:
		return PackedFloat32Array()

func _initialize() -> void:
	assert(Requirement.describe_failure({"reason": "extension_load_failed", "load_status": 1}).contains("extension_load_failed"))
	assert(Requirement.describe_failure({"reason": "missing_method", "method": "example"}).contains("example"))
	assert(not Requirement.inspect_candidate(null).ok)
	assert(not Requirement.inspect_candidate(MissingDetails.new()).ok)
	assert(not Requirement.inspect_candidate(Broken.new()).ok)
	assert(Requirement.inspect_candidate(Complete.new()).ok)
	var invalid := PackedFloat32Array()
	invalid.resize(8)
	invalid[0] = NAN
	assert(not Requirement.valid_samples(invalid, 2))
	assert(not Requirement.valid_samples([], 2))
	print("Native stardust capability checks passed")
	quit(0)
