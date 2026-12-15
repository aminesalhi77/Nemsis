extends RefCounted
## Capability preflight for the live island's mandatory native stardust.
## Kept separate so missing/old/broken implementations can be tested without
## loading a world or mutating a save.
const CLASS_NAME := "NemsisCampaignFX"
const MESSAGE := "The floating sanctuary requires the native stardust library for this platform. Build and install the matching debug or release library, then restart Godot. See Native/CampaignFX/README.md. Your island was not opened."

static func probe() -> Dictionary:
	if not ClassDB.class_exists("NemsisIslandStardust") or not ClassDB.can_instantiate("NemsisIslandStardust"):
		return {"ok": false, "reason": "missing_stardust_renderer"}
	if not ClassDB.class_exists(CLASS_NAME):
		return {"ok": false, "reason": "missing_class"}
	return inspect_candidate(ClassDB.instantiate(CLASS_NAME))

static func valid_samples(value: Variant, count: int) -> bool:
	if not value is PackedFloat32Array or value.size() != count * 4:
		return false
	for number: float in value:
		if not is_finite(number):
			return false
	return true

static func inspect_candidate(candidate: Variant) -> Dictionary:
	if not candidate is Object or not is_instance_valid(candidate):
		return {"ok": false, "reason": "unavailable"}
	for method: String in ["sample_ambient_motes", "sample_ambient_details"]:
		if not candidate.has_method(method):
			return {"ok": false, "reason": "missing_method"}
		var count: int = 32 if method == "sample_ambient_motes" else 12
		var samples: Variant = candidate.call(method, 0.5, 1, count)
		if not valid_samples(samples, count):
			return {"ok": false, "reason": "invalid_samples"}
	return {"ok": true}
