extends RefCounted
## Match authored deliveries, never infer area damage from a gene.
static func style_for(spec: Dictionary, identity: String) -> int:
	var delivery: String = str(spec.get("delivery", ""))
	var style: String = str(spec.get("vfx_style", ""))
	if identity == "RiftBellower" or style.begins_with("rift_"):
		return -1
	# Ground-anchored follow-through for future explicitly authored attacks.
	# These are visual-only and never add targets or damage.
	if delivery in ["ground_wave", "leap"]:
		match str(spec.get("library_area", "")):
			"flame_wave": return 0
			"ice_field": return 2
			"lightning_storm": return 3
			"mecha_salvo": return 7
	match identity:
		"Terra":
			# PL4: the native TerraFaultlineSlamVFX owns this attack. Restore "return 4" to roll back.
			if delivery == "ground_wave" and style == "terra_faultline_slam": return -1
		"Cheester":
			if delivery == "ground_wave" and style == "cheester_rindquake": return 4
		"CrystallineSovereign":
			if delivery == "ground_wave" and style == "sovereign_faultbreaker": return 4
			if delivery == "leap" and style == "sovereign_aetherfall": return 5
		"Gravebound":
			if delivery == "ground_wave" and style == "grave_tombstone_tremor": return 9
		"Aqua":
			# PL5: the native NemsisAquaTidalSurge owns this attack. Restore "return 1" to roll back.
			if delivery == "ranged" and style == "aqua_tidal_surge": return -1
		"Umbra":
			# PL9: the native NemsisUmbraAbyssalMaw owns this attack. Restore "return 6" to roll back.
			if delivery == "ranged" and style == "umbra_abyssal_maw": return -1
		"Prism":
			# PL3: the native NemsisPrismSpectrumFracture owns this attack. Restore "return 8" to roll back.
			if delivery == "ranged" and style == "prism_spectrum_fracture": return -1
	return -1
