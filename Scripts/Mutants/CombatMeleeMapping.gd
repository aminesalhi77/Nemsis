extends RefCounted
## Explicit authored action matching only; Rift Bellower and unknown moves keep
## their existing presentation. A contact accent never changes the hit clock.
static func style_for(spec: Dictionary, identity: String) -> int:
	var style: String = str(spec.get("vfx_style", ""))
	var delivery: String = str(spec.get("delivery", ""))
	if identity == "RiftBellower" or style.begins_with("rift_"):
		return -1
	# Future authored clips opt in explicitly; no gene-based inference.
	var requested: String = str(spec.get("library_melee", ""))
	if delivery == "melee":
		match requested:
			"claw_rake": return 0
			"cross_cut": return 2
			"piercing_thrust": return 3
			"weapon_sweep": return 8
	elif delivery in ["ground_wave", "leap"] and requested == "ground_stomp":
		return 5
	match identity:
		"Cheester":
			if style == "cheester_reactor_knuckle" and delivery == "melee": return 7
		"Mecha":
			# PL8: the native NemsisMechaReactorBreaker owns this contact. Restore "return 7" to roll back.
			if style == "mecha_reactor_breaker" and delivery == "melee": return -1
		"AbyssalDiver":
			if style == "diver_piston_breaker" and delivery == "melee": return 7
		"CrystallineSovereign":
			if style == "sovereign_prism_cleave" and delivery == "melee": return 1
			if style == "sovereign_aetherfall" and delivery == "leap": return 9
		"WolfskinWarden":
			if style == "warden_faultline_executioner" and delivery == "melee": return 4
			if style == "warden_skyfall" and delivery == "leap": return 9
	return -1

# Study contact points are style-dependent. Return the unmirrored local anchor.
static func contact_point(style: int, side: float) -> Vector2:
	var unit: float = side / 500.0
	var center: Vector2 = Vector2(0.52, 0.5) * side
	if style == 1:
		center.x += 67.5 * unit
	elif style == 5:
		center.y += 54.0 * unit
	elif style == 6:
		center.x += 29.7 * unit
	elif style == 9:
		center.y += 67.5 * unit
	return center

static func phase_at_contact(style: int) -> float:
	return 0.31 if style == 9 else 0.16
