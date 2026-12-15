extends RefCounted
## Explicit matches only: avoid imposing a generic bolt on authored beams,
## summons, continuous dragons, or unrelated ranged and ground-wave attacks.
static func style_for(spec: Dictionary, identity: String) -> int:
	if str(spec.get("delivery", "")) != "ranged":
		return -1
	var authored: String = str(spec.get("vfx_style", ""))
	# The existing generic ranged VFX contract explicitly names these styles.
	# No current catalog motion uses them; support future authored moves without
	# guessing from genes, or changing any existing special character effect.
	if identity == "RiftBellower" or authored.begins_with("rift_"):
		return -1
	if str(spec.get("library_projectile", "")) == "mecha_plasma":
		return 7
	match authored:
		"ranged_ice": return 3
		"ranged_lightning": return 2
		"ranged_earth": return 4
	match identity:
		"Pyro":
			# PL6: the native NemsisPyroCinderCast owns this attack. Restore "return 0" to roll back.
			if authored == "pyro_cinder_cast": return -1
		"Aqua":
			# PL5: the native NemsisAquaTidalSurge owns this attack. Restore "return 1" to roll back.
			if authored == "aqua_tidal_surge": return -1
		"Aether":
			# PL7: the native NemsisAetherCelestialGale owns this attack. Restore "return 5" to roll back.
			if authored == "aether_celestial_gale": return -1
		"Umbra":
			# PL9: the native NemsisUmbraAbyssalMaw owns this attack. Restore "return 6" to roll back.
			if authored == "umbra_abyssal_maw": return -1
		"Prism":
			# PL3: the native NemsisPrismSpectrumFracture owns this attack. Restore "return 8" to roll back.
			if authored == "prism_spectrum_fracture": return -1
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
