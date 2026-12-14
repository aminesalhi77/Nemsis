extends RefCounted
## Explicit matches only: avoid imposing a generic bolt on authored beams,
## summons, continuous dragons, or unrelated ranged and ground-wave attacks.
static func style_for(spec: Dictionary, identity: String) -> int:
	if str(spec.get("delivery", "")) != "ranged":
		return -1
	var authored: String = str(spec.get("vfx_style", ""))
	match identity:
		"Pyro":
			if authored == "pyro_cinder_cast": return 0
		"Aqua":
			if authored == "aqua_tidal_surge": return 1
		"Aether":
			if authored == "aether_celestial_gale": return 5
		"Prism":
			if authored == "prism_spectrum_fracture": return 8
		"Gravebound":
			if authored == "gravebound_grasp": return 9
	return -1

## Returns negative outside the release-to-contact window or for invalid specs.
static func travel_progress(spec: Dictionary, seconds: float) -> float:
	if not spec.has("fps") or not spec.has("release") or not spec.has("impact"):
		return -1.0
	var fps: float = float(spec["fps"])
	var release: float = float(spec["release"])
	var impact: float = float(spec["impact"])
	if not is_finite(seconds) or not is_finite(fps) or not is_finite(release) or not is_finite(impact):
		return -1.0
	if fps <= 0.0 or release < 0.0 or impact <= release:
		return -1.0
	var frame: float = seconds * fps
	if frame < release or frame >= impact:
		return -1.0
	return clampf((frame - release) / (impact - release), 0.0, 1.0)
