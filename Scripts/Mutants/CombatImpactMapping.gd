extends RefCounted
## Maps approved lab impact studies to existing attacks. Visual selection only.
## Unknown genes/styles and Rift Bellower intentionally retain existing effects.

static func style_for(spec: Dictionary, identity: String) -> int:
	if identity == "RiftBellower" or str(spec.get("vfx_style", "")).begins_with("rift_"):
		return -1
	var authored_style: String = str(spec.get("vfx_style", ""))
	# Explicit opt-in for a future authored ice/lightning contact, independent
	# of its existing character-specific visual style.
	match str(spec.get("library_impact", "")):
		"ice_fracture": return 2
		"lightning_contact": return 3
	match authored_style:
		"ranged_fire": return 0
		"ranged_ice": return 2
		"ranged_lightning": return 3
		"ranged_earth": return 4
	# PL4: Faultline Slam impacts come from the native TerraFaultlineSlamVFX. Gene-level
	# Terra (Crownfall, Gravebound, Cheester, Serpent) keeps style 4. Restore the
	# "return 4" for this attack only by removing this guard.
	if authored_style == "terra_faultline_slam":
		return -1
	# PL5: Tidal Surge impacts come from the native NemsisAquaTidalSurge. Restore the
	# gene-level "Aqua" return by removing this guard.
	if authored_style == "aqua_tidal_surge":
		return -1
	# PL6: Cinder Cast impacts come from the native NemsisPyroCinderCast. Restore the
	# gene-level "Pyro" return by removing this guard.
	if authored_style == "pyro_cinder_cast":
		return -1
	# PL7: Celestial Gale impacts come from the native NemsisAetherCelestialGale. Restore the
	# gene-level "Aether" return by removing this guard.
	if authored_style == "aether_celestial_gale":
		return -1
	# PL8: Reactor Breaker contact comes from the native NemsisMechaReactorBreaker. Restore the
	# gene-level "Mecha" return by removing this guard.
	if authored_style == "mecha_reactor_breaker":
		return -1
	# PL9: Abyssal Maw impacts come from the native NemsisUmbraAbyssalMaw. Restore the
	# gene-level "Umbra" return by removing this guard.
	if authored_style == "umbra_abyssal_maw":
		return -1
	var gene: String = str(spec.get("gene", ""))
	if identity == "Gravebound" and gene == "Umbra":
		return 9
	match gene:
		"Pyro": return 0
		"Aqua": return 1
		"Terra": return 4
		"Aether": return 5
		"Umbra": return 6
		"Mecha": return 7
		# PL3: Prism impacts come from the native NemsisPrismSpectrumFracture. Restore "return 8" to roll back.
		"Prism": return -1
	return -1

static func contact_age(spec: Dictionary, seconds: float) -> float:
	if not spec.has("impact") or not spec.has("fps"):
		return -1.0
	var fps: float = float(spec["fps"])
	if not is_finite(fps) or fps <= 0.0 or not is_finite(seconds):
		return -1.0
	var impact: float = float(spec["impact"])
	if not is_finite(impact) or impact < 0.0:
		return -1.0
	return seconds - impact / fps
