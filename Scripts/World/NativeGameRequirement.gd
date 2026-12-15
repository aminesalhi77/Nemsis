extends RefCounted
## Minimum native API required by the game, independently of any one scene.
const Stardust = preload("res://Scripts/World/NativeStardustRequirement.gd")
const MESSAGE := "The game requires its native C/C++ library for this platform. Build and install the matching debug or release library, then restart Godot. See Native/CampaignFX/README.md. Saving has been paused."
const METHODS := [
	"sample_embers", "sample_ring", "sample_boss_burst", "sample_fire_plumes",
	"sample_impact_fragments", "sample_projectile_trail", "sample_status_motes",
	"sample_status_details", "sample_melee_path", "sample_reward_motes",
	"sample_reward_details", "sample_building_motes", "sample_breeding_motes",
	"sample_breeding_details", "sample_ui_motes", "sample_ui_details",
	"sample_elemental_impact", "sample_elemental_area", "sample_ambient_motes",
	"sample_ambient_details"
]

static func probe() -> Dictionary:
	if not ClassDB.class_exists("NemsisIslandStardust") or not ClassDB.can_instantiate("NemsisIslandStardust"):
		return {"ok": false, "reason": "missing_stardust_renderer"}
	if not ClassDB.class_exists(Stardust.CLASS_NAME):
		return {"ok": false, "reason": "missing_class"}
	return inspect_candidate(ClassDB.instantiate(Stardust.CLASS_NAME))

static func inspect_candidate(candidate: Variant) -> Dictionary:
	if not candidate is Object or not is_instance_valid(candidate):
		return {"ok": false, "reason": "unavailable"}
	for method: String in METHODS:
		if not candidate.has_method(method):
			return {"ok": false, "reason": "missing_method", "method": method}
	return Stardust.inspect_candidate(candidate)
