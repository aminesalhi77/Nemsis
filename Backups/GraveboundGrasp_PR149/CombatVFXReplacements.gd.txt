extends RefCounted
## User-approved replacements, keyed by exact rig identity and motion. Style
## numbers are the existing library's zero-based indices. No combat rules here.
const REPLACEMENTS := {
	"Gravebound:attack_umbra": {"melee": 0, "extra_projectile": 9, "extra_impact": 9},
	"CrystallineSovereign:attack_prism": {"melee": 2, "extra_melee": 1},
	"Aqua:attack_aqua": {"projectile": 3, "impact": 2, "extra_projectile": 1, "extra_impact": 1, "extra_area": 1},
	"CrowReactor:attack_mecha": {"projectile": 2, "impact": 3, "area": 7, "extra_projectile": 7},
	"Terra:attack_terra": {"projectile": 4, "impact": 4},
	"AbyssalDiver:attack_aqua": {"area": 2},
	"SkeletonKing:attack_terra": {"area": 3},
}

static func for_motion(identity: String, motion: String) -> Dictionary:
	var key: String = identity + ":" + motion
	return (REPLACEMENTS.get(key, {}) as Dictionary).duplicate(true)
