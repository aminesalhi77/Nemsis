extends RefCounted
## Provisional direct-purchase prices. Placement still settles payment only
## after a valid footprint, and the current assignment model permits one/gene.
const SCENES: Array[String] = ["PyroHabitat", "TerraHabitat", "AquaHabitat", "MechaHabitat", "AetherHabitat", "UmbraHabitat", "PrismHabitat"]
const PRICES: Array[int] = [300, 600, 1200]

static func is_habitat(scene_name: String) -> bool:
	return scene_name in SCENES

static func price(scene_name: String, level: int) -> int:
	if not is_habitat(scene_name) or level < 1 or level > PRICES.size():
		return -1
	return PRICES[level - 1]
