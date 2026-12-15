extends RefCounted
## Capability preflight for the live island's mandatory native stardust.
## Kept separate so missing/old/broken implementations can be tested without
## loading a world or mutating a save.
const CLASS_NAME := "NemsisCampaignFX"
const MESSAGE := "The floating sanctuary requires the native stardust library for this platform. Build and install the matching debug or release library, then restart Godot. See Native/CampaignFX/README.md. Your island was not opened."

const EXTENSION_PATH := "res://Native/CampaignFX/campaign_fx.gdextension"

# Godot normally loads extensions from its generated extension list. Try an
# explicit load as well when the list has not loaded this extension yet.
static func ensure_extension_loaded() -> Dictionary:
	if GDExtensionManager.is_extension_loaded(EXTENSION_PATH):
		return {"ok": true}
	var status: int = GDExtensionManager.load_extension(EXTENSION_PATH)
	if not GDExtensionManager.is_extension_loaded(EXTENSION_PATH):
		return {"ok": false, "reason": "extension_load_failed", "load_status": status}
	return {"ok": true}

static func probe() -> Dictionary:
	var load_result := ensure_extension_loaded()
	if not load_result.get("ok", false):
		return load_result
	if not ClassDB.class_exists("NemsisIslandStardust"):
		return {"ok": false, "reason": "missing_stardust_renderer"}
	if not ClassDB.can_instantiate("NemsisIslandStardust"):
		return {"ok": false, "reason": "stardust_renderer_not_instantiable"}
	return {"ok": true}

static func describe_failure(result: Dictionary) -> String:
	var reason := str(result.get("reason", "unknown"))
	var details := "Native check: " + reason
	if result.has("load_status"):
		details += " (extension load status %s)" % str(result["load_status"])
	if result.has("method"):
		details += " (method %s)" % str(result["method"])
	return details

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
