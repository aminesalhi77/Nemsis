extends RefCounted
class_name MutantVisuals
## Explicit identity registry. Unknown/unconverted mutants get a neutral marker,
## never another named mutant's art. This does not implement gene damage rules.

const ROOT: String = "res://Assets/Mutants/"
const ENTRIES: Dictionary = {
	"TideglassRanger": {"id": "mutant_115", "folder": "TideglassRanger/", "rig": "TideglassRanger_Rig.json", "motion": "TideglassRanger_Motion.json", "master": "TideglassRanger_Keyed.png", "portrait": Rect2(755, 60, 240, 250)},
	"RiftBellower": {"id": "mutant_114", "folder": "RiftBellower/", "rig": "RiftBellower_Rig.json", "motion": "RiftBellower_Motion.json", "master": "RiftBellower_Keyed.png", "portrait": Rect2(830, 90, 220, 220)},
	"Cheester": {"id": "mutant_011", "folder": "Cheester/", "rig": "Cheester_Rig.json", "motion": "Cheester_Motion.json", "master": "Cheester_Keyed.png", "portrait": Rect2(960, 0, 740, 690)},
	"CrystallineSovereign": {"id": "mutant_063", "folder": "CrystallineSovereign/", "rig": "Sovereign_Rig.json", "motion": "Sovereign_Motion.json", "master": "Sovereign_Keyed.png", "portrait": Rect2(245, 0, 430, 470)},
	"WolfskinWarden": {"id": "mutant_072", "folder": "WolfskinWarden/", "rig": "WolfskinWarden_Rig.json", "motion": "WolfskinWarden_Motion.json", "master": "WolfskinWarden_Keyed.png", "portrait": Rect2(520, 0, 410, 480)},
	"CrowReactor": {"id": "mutant_113", "folder": "CrowReactor/", "rig": "CrowReactor_Rig.json", "motion": "CrowReactor_Motion.json", "master": "CrowReactor_Keyed.png", "portrait": Rect2(400, 100, 380, 340)},
	"EmberSerpent": {"id": "mutant_112", "folder": "EmberSerpent/", "rig": "EmberSerpent_Rig.json", "motion": "EmberSerpent_Motion.json", "master": "EmberSerpent_Keyed.png", "portrait": Rect2(820, 0, 390, 350)},
	"DreadCavalier": {"id": "mutant_111", "folder": "DreadCavalier/", "rig": "DreadCavalier_Rig.json", "motion": "DreadCavalier_Motion.json", "master": "DreadCavalier_Keyed.png", "portrait": Rect2(475, 10, 170, 200)},
	"SkeletonKing": {"id": "mutant_110", "folder": "SkeletonKing/", "rig": "SkeletonKing_Rig.json", "motion": "SkeletonKing_Motion.json", "master": "SkeletonKing_Keyed.png", "portrait": Rect2(420, 20, 145, 225)},
	"AbyssalDiver": {"id": "mutant_109", "folder": "AbyssalDiver/", "rig": "AbyssalDiver_Rig.json", "motion": "AbyssalDiver_Motion.json", "master": "AbyssalDiver_Keyed.png", "portrait": Rect2(185, 0, 235, 250)},
	"Gravebound": {"id": "mutant_108", "folder": "Gravebound/", "rig": "Gravebound_Rig.json", "motion": "Gravebound_Motion.json", "master": "Gravebound_Keyed.png", "portrait": Rect2(350, 20, 280, 280)},
	"Prism": {"id": "mutant_107", "folder": "Prism/", "rig": "Prism_Rig.json", "motion": "Prism_Motion.json", "master": "Prism_Keyed.png", "portrait": Rect2(210, 5, 340, 300)},
	"Mecha": {"id": "mutant_106", "folder": "Mecha/", "rig": "Mecha_Rig.json", "motion": "Mecha_Motion.json", "master": "Mecha_Keyed.png", "portrait": Rect2(330, 15, 290, 265)},
	"Umbra": {"id": "mutant_105", "folder": "Umbra/", "rig": "Umbra_Rig.json", "motion": "Umbra_Motion.json", "master": "Umbra_Keyed.png", "portrait": Rect2(480, 10, 300, 235)},
	"Aether": {"id": "mutant_104", "folder": "Aether/", "rig": "Aether_Rig.json", "motion": "Aether_Motion.json", "master": "Aether_Keyed.png", "portrait": Rect2(320, 90, 300, 260)},
	"Terra": {"id": "mutant_103", "folder": "Terra/", "rig": "Terra_Rig.json", "motion": "Terra_Motion.json", "master": "Terra_Keyed.png", "portrait": Rect2(350, 10, 320, 270)},
	"Aqua": {"id": "mutant_102", "folder": "Aqua/", "rig": "Aqua_Rig.json", "motion": "Aqua_Motion.json", "master": "Aqua_Keyed.png", "portrait": Rect2(240, 125, 280, 220)},
	"Pyro": {"id": "mutant_101", "folder": "Pyro/", "rig": "Pyro_Rig.json", "motion": "Pyro_Motion.json", "master": "Pyro_Keyed.png", "portrait": Rect2(230, 0, 310, 315)},
	"Unrigged": {"id": "", "folder": "Unrigged/", "rig": "Placeholder_Rig.json", "motion": "Placeholder_Motion.json", "master": "Placeholder.svg", "portrait": Rect2(64, 0, 384, 440)}
}

static func resolve(mutant_id: String = "", prefix: String = "", mutant_name: String = "") -> String:
	for key in ENTRIES:
		if not mutant_id.is_empty() and str(ENTRIES[key]["id"]) == mutant_id:
			return str(key)
	# Old saves may have inherited the prototype's global Cheester fallback.
	# A non-matching ID must never be reidentified from that stale prefix.
	if not mutant_id.is_empty():
		return "Unrigged"
	if prefix in ENTRIES:
		return prefix
	var compact: String = mutant_name.replace("[BOSS] ", "").replace(" ", "")
	return compact if compact in ENTRIES else "Unrigged"

static func for_data(data: Dictionary) -> Dictionary:
	var identity: String = str(data.get("template_id", data.get("id", "")))
	return definition(resolve(identity, str(data.get("sheet_prefix", "")), str(data.get("name", ""))))

static func definition(key: String) -> Dictionary:
	var safe: String = key if key in ENTRIES else "Unrigged"
	var entry: Dictionary = ENTRIES[safe]
	var base: String = ROOT + str(entry["folder"])
	return {"prefix": safe, "rig": base + str(entry["rig"]), "motion": base + str(entry["motion"]), "master": base + str(entry["master"]), "idle": load(base + str(entry["master"])) as Texture2D}

static func portrait(key: String = "Cheester") -> AtlasTexture:
	var safe: String = key if key in ENTRIES else "Unrigged"
	var entry: Dictionary = ENTRIES[safe]
	var atlas := AtlasTexture.new()
	atlas.atlas = load(ROOT + str(entry["folder"]) + str(entry["master"])) as Texture2D
	atlas.region = entry["portrait"]
	return atlas

static func portrait_for_data(data: Dictionary) -> AtlasTexture:
	var entry: Dictionary = for_data(data)
	return portrait(str(entry["prefix"]))
