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
	var renderer := Stardust.probe()
	if not renderer.get("ok", false):
		return renderer
	if not ClassDB.class_exists("NemsisSovereignCleave") or not ClassDB.can_instantiate("NemsisSovereignCleave") or not ClassDB.class_has_method("NemsisSovereignCleave", "get_phase_values"):
		return {"ok": false, "reason": "missing_native_sovereign_cleave_rebuild_library"}
	if not ClassDB.class_exists("NemsisSovereignVoidflame") or not ClassDB.can_instantiate("NemsisSovereignVoidflame") or not ClassDB.class_has_method("NemsisSovereignVoidflame", "sample"):
		return {"ok": false, "reason": "missing_native_sovereign_voidflame_rebuild_library"}
	if not ClassDB.class_exists("NemsisSovereignFaultbreaker") or not ClassDB.can_instantiate("NemsisSovereignFaultbreaker") or not ClassDB.class_has_method("NemsisSovereignFaultbreaker", "sample") or not ClassDB.class_has_method("NemsisSovereignFaultbreaker", "sample_fragments"):
		return {"ok": false, "reason": "missing_native_sovereign_faultbreaker_rebuild_library"}
	if not ClassDB.class_exists("NemsisSovereignAetherfall") or not ClassDB.can_instantiate("NemsisSovereignAetherfall") or not ClassDB.class_has_method("NemsisSovereignAetherfall", "sample"):
		return {"ok": false, "reason": "missing_native_sovereign_aetherfall_rebuild_library"}
	if not ClassDB.class_exists("NemsisGraveboundTremor") or not ClassDB.can_instantiate("NemsisGraveboundTremor") or not ClassDB.class_has_method("NemsisGraveboundTremor", "sample") or not ClassDB.class_has_method("NemsisGraveboundTremor", "sample_terrain") or not ClassDB.class_has_method("NemsisGraveboundTremor", "sample_spirits"):
		return {"ok": false, "reason": "missing_native_gravebound_tremor_rebuild_library"}
	if not ClassDB.class_exists("NemsisGraveboundGrasp") or not ClassDB.can_instantiate("NemsisGraveboundGrasp") or not ClassDB.class_has_method("NemsisGraveboundGrasp", "sample") or not ClassDB.class_has_method("NemsisGraveboundGrasp", "sample_hand"):
		return {"ok": false, "reason": "missing_native_gravebound_grasp_rebuild_library"}
	if not ClassDB.class_exists("NemsisDiverHadalGrasp") or not ClassDB.can_instantiate("NemsisDiverHadalGrasp") or not ClassDB.class_has_method("NemsisDiverHadalGrasp", "sample"):
		return {"ok": false, "reason": "missing_native_diver_hadal_grasp_rebuild_library"}
	if not ClassDB.class_exists("NemsisKingRoyalEclipse") or not ClassDB.can_instantiate("NemsisKingRoyalEclipse") or not ClassDB.class_has_method("NemsisKingRoyalEclipse", "sample") or not ClassDB.class_has_method("NemsisKingRoyalEclipse", "sample_stream") or not ClassDB.class_has_method("NemsisKingRoyalEclipse", "sample_shards") or not ClassDB.class_has_method("NemsisKingRoyalEclipse", "sample_motes"):
		return {"ok": false, "reason": "missing_native_king_royal_eclipse_rebuild_library"}
	for method: String in ["sample", "sample_reach", "sample_lance", "sample_sparks", "sample_embers", "sample_dust", "sample_motes", "sample_ring", "sample_filaments", "sample_whip", "sample_afterglow", "sample_shards", "sample_rays", "sample_arcs", "sample_beads", "sample_scorch", "sample_flares", "sample_shockwave", "sample_spark_streaks", "sample_ember_trails", "sample_kickup", "sample_residue", "sample_glints", "sample_wind", "sample_contact_dust", "sample_cracks", "sample_heat", "sample_pulses", "sample_shed", "sample_dust_streaks", "sample_debris", "sample_echoes", "sample_sigil", "sample_judder", "sample_aftershock"]:
		if not ClassDB.class_has_method("NemsisKingSovereignDrive", method):
			return {"ok": false, "reason": "missing_native_king_sovereign_drive_rebuild_library"}
	if not ClassDB.class_exists("NemsisKingSovereignDrive") or not ClassDB.can_instantiate("NemsisKingSovereignDrive"):
		return {"ok": false, "reason": "missing_native_king_sovereign_drive_rebuild_library"}
	if not ClassDB.class_exists("NemsisSerpentBreath") or not ClassDB.can_instantiate("NemsisSerpentBreath") or not ClassDB.class_has_method("NemsisSerpentBreath", "sample"):
		return {"ok": false, "reason": "missing_native_serpent_breath_rebuild_library"}
	if not ClassDB.class_exists("NemsisSerpentBlackSun") or not ClassDB.can_instantiate("NemsisSerpentBlackSun") or not ClassDB.class_has_method("NemsisSerpentBlackSun", "sample"):
		return {"ok": false, "reason": "missing_native_serpent_black_sun_rebuild_library"}
	if not ClassDB.class_exists("NemsisPrismSpectrumFracture") or not ClassDB.can_instantiate("NemsisPrismSpectrumFracture"):
		return {"ok": false, "reason": "missing_native_prism_spectrum_fracture_rebuild_library"}
	for method: String in ["sample_crystal", "sample_motes", "sample_bands", "sample_core", "sample_riders", "sample_glints", "sample_shafts", "sample_burst", "sample_rings", "sample_flares", "sample_caustic", "sample_lights"]:
		if not ClassDB.class_has_method("NemsisPrismSpectrumFracture", method):
			return {"ok": false, "reason": "missing_native_prism_spectrum_fracture_rebuild_library"}
	if not ClassDB.class_exists("NemsisTerraFaultlineSlam") or not ClassDB.can_instantiate("NemsisTerraFaultlineSlam"):
		return {"ok": false, "reason": "missing_native_terra_faultline_slam_rebuild_library"}
	for method: String in ["sample_fissures", "sample_ridge", "sample_chunks", "sample_teeth", "sample_dust", "sample_shock", "sample_lights"]:
		if not ClassDB.class_has_method("NemsisTerraFaultlineSlam", method):
			return {"ok": false, "reason": "missing_native_terra_faultline_slam_rebuild_library"}
	if not ClassDB.class_exists("NemsisAquaTidalSurge") or not ClassDB.can_instantiate("NemsisAquaTidalSurge"):
		return {"ok": false, "reason": "missing_native_aqua_tidal_surge_rebuild_library"}
	for method: String in ["sample_charge", "sample_orbit", "sample_body", "sample_crests", "sample_foam", "sample_droplets", "sample_bubbles", "sample_ripples", "sample_splash", "sample_rings", "sample_lights"]:
		if not ClassDB.class_has_method("NemsisAquaTidalSurge", method):
			return {"ok": false, "reason": "missing_native_aqua_tidal_surge_rebuild_library"}
	if not ClassDB.class_exists("NemsisAetherCelestialGale") or not ClassDB.can_instantiate("NemsisAetherCelestialGale"):
		return {"ok": false, "reason": "missing_native_aether_celestial_gale_rebuild_library"}
	for method: String in ["sample_charge", "sample_motes", "sample_ribbons", "sample_stars", "sample_flares", "sample_launch", "sample_floor", "sample_arcs", "sample_burst", "sample_lights"]:
		if not ClassDB.class_has_method("NemsisAetherCelestialGale", method):
			return {"ok": false, "reason": "missing_native_aether_celestial_gale_rebuild_library"}
	if not ClassDB.class_exists("NemsisUmbraAbyssalMaw") or not ClassDB.can_instantiate("NemsisUmbraAbyssalMaw"):
		return {"ok": false, "reason": "missing_native_umbra_abyssal_maw_rebuild_library"}
	for method: String in ["sample_charge", "sample_motes", "sample_floor", "sample_surge", "sample_jaws", "sample_maw_motes", "sample_impact_arcs", "sample_rays", "sample_lights"]:
		if not ClassDB.class_has_method("NemsisUmbraAbyssalMaw", method):
			return {"ok": false, "reason": "missing_native_umbra_abyssal_maw_rebuild_library"}
	if not ClassDB.class_exists("NemsisMechaReactorBreaker") or not ClassDB.can_instantiate("NemsisMechaReactorBreaker"):
		return {"ok": false, "reason": "missing_native_mecha_reactor_breaker_rebuild_library"}
	for method: String in ["sample_charge", "sample_bolts", "sample_rings", "sample_trail", "sample_drive", "sample_contact_rings", "sample_diamonds", "sample_impact_arcs", "sample_sparks", "sample_lights"]:
		if not ClassDB.class_has_method("NemsisMechaReactorBreaker", method):
			return {"ok": false, "reason": "missing_native_mecha_reactor_breaker_rebuild_library"}
	if not ClassDB.class_exists("NemsisPyroCinderCast") or not ClassDB.can_instantiate("NemsisPyroCinderCast"):
		return {"ok": false, "reason": "missing_native_pyro_cinder_cast_rebuild_library"}
	for method: String in ["sample_charge", "sample_motes", "sample_bolt", "sample_wisps", "sample_embers", "sample_smoke", "sample_launch", "sample_floor", "sample_rings", "sample_scorch", "sample_sparks", "sample_lights"]:
		if not ClassDB.class_has_method("NemsisPyroCinderCast", method):
			return {"ok": false, "reason": "missing_native_pyro_cinder_cast_rebuild_library"}
	if not ClassDB.class_exists(Stardust.CLASS_NAME):
		return {"ok": false, "reason": "missing_class"}
	var candidate: Variant = ClassDB.instantiate(Stardust.CLASS_NAME)
	if not candidate is Object or not is_instance_valid(candidate):
		return {"ok": false, "reason": "unavailable"}
	# Other effect samplers are checked by their own callers. They are not a
	# prerequisite for opening the menu or rendering the native island field.
	return {"ok": true}

static func inspect_candidate(candidate: Variant) -> Dictionary:
	if not candidate is Object or not is_instance_valid(candidate):
		return {"ok": false, "reason": "unavailable"}
	for method: String in METHODS:
		if not candidate.has_method(method):
			return {"ok": false, "reason": "missing_method", "method": method}
	return Stardust.inspect_candidate(candidate)
