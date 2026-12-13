extends RefCounted
## Approved provisional limits; all habitat genes share one pool.
const HABITATS := ["pyrohabitat", "terrahabitat", "aquahabitat", "mechahabitat", "aetherhabitat", "umbrahabitat", "prismhabitat"]
const HABITAT_CAPS := [2, 3, 4, 5, 6, 7, 8, 9, 10, 12]
const MINE_CAPS := [1, 2, 2, 3, 3, 4, 4, 5, 5, 6]
const VAULT_CAPS := [1, 1, 2, 2, 2, 3, 3, 3, 4, 4]

static func key(scene_name: String) -> String:
	return scene_name.to_lower().replace(" ", "")

static func is_habitat(scene_name: String) -> bool:
	return key(scene_name) in HABITATS

static func is_shared_or_repeatable(scene_name: String) -> bool:
	return is_habitat(scene_name) or key(scene_name) in ["goldmine", "goldvault"]

static func limit(scene_name: String, th_level: int) -> int:
	var index: int = clampi(th_level, 1, 10) - 1
	var name_key: String = key(scene_name)
	if name_key == "citypath":
		return 1000000 # Finite map occupancy is the practical limit.
	if name_key in HABITATS:
		return HABITAT_CAPS[index]
	if name_key == "goldmine":
		return MINE_CAPS[index]
	if name_key == "goldvault":
		return VAULT_CAPS[index]
	# Keep existing shop uniqueness for Town Hall, breeder and other buildings.
	return 1
