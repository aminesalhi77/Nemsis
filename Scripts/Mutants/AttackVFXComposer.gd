extends RefCounted
class_name AttackVFXComposer
## Absolute-time, inspectable render packets. No RNG, process, timers, physics,
## camera flash or mutation of the fighter. All paths are built in effect space.
var _out: Array[Dictionary] = []
var _time: float
var _unit: float
var _socket: Callable
var _tint: Color
var _role: String = "travel"
var _cheese: bool
var _cheester_knuckle: bool
var _cheester_rindquake: bool
var _sovereign_cleave: bool
var _sovereign_voidflame: bool
var _sovereign_aetherfall: bool
var _sovereign_faultbreaker: bool
var _warden_faultline: bool
var _warden_howl: bool
var _warden_skyfall: bool
var _terra: bool
var _aether: bool
var _umbra: bool
var _mecha: bool
var _prism: bool
var _grave: bool
var _diver: bool
var _king: bool
var _cavalier: bool
var _serpent: bool
var _serpent_dark: bool
var _serpent_aether: bool
var _serpent_terra: bool
var _crow: bool
var _crow_umbra: bool
var _crow_pyro: bool

func compose(spec: Dictionary, seconds: float, context: Dictionary, socket_query: Callable) -> Array[Dictionary]:
	_out = []
	_time = seconds
	_unit = float(context["unit"])
	_socket = socket_query
	_cheese = str(context["identity"]) == "Cheester"
	_cheester_knuckle = _cheese and str(spec.get("vfx_style", "")) == "cheester_reactor_knuckle"
	_cheester_rindquake = _cheese and str(spec.get("vfx_style", "")) == "cheester_rindquake"
	_sovereign_cleave = str(context["identity"]) == "CrystallineSovereign" and str(spec.get("vfx_style", "")) == "sovereign_prism_cleave"
	_sovereign_voidflame = str(context["identity"]) == "CrystallineSovereign" and str(spec.get("vfx_style", "")) == "sovereign_voidflame"
	_sovereign_aetherfall = str(context["identity"]) == "CrystallineSovereign" and str(spec.get("vfx_style", "")) == "sovereign_aetherfall"
	_sovereign_faultbreaker = str(context["identity"]) == "CrystallineSovereign" and str(spec.get("vfx_style", "")) == "sovereign_faultbreaker"
	_warden_faultline = str(context["identity"]) == "WolfskinWarden" and str(spec.get("vfx_style", "")) == "warden_faultline_executioner"
	_warden_howl = str(context["identity"]) == "WolfskinWarden" and str(spec.get("vfx_style", "")) == "warden_wolfsbane_howl"
	_warden_skyfall = str(context["identity"]) == "WolfskinWarden" and str(spec.get("vfx_style", "")) == "warden_skyfall"
	_terra = str(context["identity"]) == "Terra"
	_aether = str(context["identity"]) == "Aether"
	_umbra = str(context["identity"]) == "Umbra"
	_mecha = str(context["identity"]) == "Mecha"
	_prism = str(context["identity"]) == "Prism"
	_grave = str(context["identity"]) == "Gravebound"
	_diver = str(context["identity"]) == "AbyssalDiver"
	_king = str(context["identity"]) == "SkeletonKing"
	_cavalier = str(context["identity"]) == "DreadCavalier"
	_serpent = str(context["identity"]) == "EmberSerpent"
	_serpent_dark = _serpent and str(spec["gene"]) == "Umbra"
	_serpent_aether = _serpent and str(spec["gene"]) == "Aether"
	_serpent_terra = _serpent and str(spec["gene"]) == "Terra"
	_crow = str(context["identity"]) == "CrowReactor" and str(spec["gene"]) == "Mecha"
	_crow_umbra = str(context["identity"]) == "CrowReactor" and str(spec["gene"]) == "Umbra"
	_crow_pyro = str(context["identity"]) == "CrowReactor" and str(spec["gene"]) == "Pyro"
	_tint = _palette(str(spec["gene"]))
	var fps: float = float(spec["fps"])
	var frame: float = seconds * fps
	var release: float = float(spec["release"]) / fps
	var contact: float = float(spec["impact"]) / fps
	var tip := Vector2(float(spec["tip"][0]), float(spec["tip"][1]))
	var muzzle: Vector2 = _socket.call(seconds, tip)
	var target: Vector2 = context["target"]
	var home: Vector2 = context["home"]
	var direction: Vector2 = (target - home).normalized()
	if direction.length_squared() < 0.01:
		direction = Vector2.RIGHT
	var delivery: String = str(spec["delivery"])
	var ranged_style := str(spec.get("vfx_style", ""))
	if delivery in ["ranged", "ground_wave"] and ranged_style in ["ranged_fire", "ranged_ice", "ranged_lightning", "ranged_earth", "ranged_staff"]:
		_compose_ranged_style(ranged_style, muzzle, target, direction, release, contact)
		return _out
	_role = "windup"
	if frame > 3 and seconds < release:
		if not _crow and not _crow_umbra and not _crow_pyro and not _serpent_dark and not _serpent_aether and not _serpent_terra:
			_charge(muzzle, smoothstep(3, float(spec["release"]), frame), str(spec["gene"]))
		if _cheester_knuckle:
			_cheester_knuckle_charge(muzzle, smoothstep(3.0, float(spec["release"]), frame))
		if _sovereign_cleave:
			_sovereign_cleave_charge(muzzle, context["feet"], smoothstep(3.0, float(spec["release"]), frame))
		if _sovereign_voidflame:
			_sovereign_void_charge(muzzle, context["feet"], smoothstep(3.0, float(spec["release"]), frame))
		if _sovereign_aetherfall:
			_sovereign_aether_charge(muzzle, home, smoothstep(3.0, float(spec["travel_start"]), frame), frame, float(spec["travel_start"]))
		if _sovereign_faultbreaker:
			_sovereign_fault_charge(muzzle, home, smoothstep(3.0, float(spec["release"]), frame))
		if _warden_faultline:
			_warden_fault_charge(muzzle, context["feet"], smoothstep(3.0, float(spec["release"]), frame))
		if _warden_howl:
			_warden_howl_charge(muzzle, smoothstep(3.0, float(spec["release"]), frame))
		if _warden_skyfall:
			_warden_skyfall_charge(muzzle, home, frame, float(spec["travel_start"]))
		if _serpent_aether:
			_serpent_celestial_charge(muzzle.lerp(home, .35), smoothstep(3.0, float(spec["release"]), frame))
		elif _serpent_terra:
			_serpent_fault_charge(home, smoothstep(3.0, float(spec["release"]), frame))
		elif _serpent_dark:
			_serpent_black_charge(muzzle, (target - muzzle).normalized() if muzzle.distance_squared_to(target) > .01 else direction, smoothstep(3.0, float(spec["release"]), frame))
		elif _crow_pyro:
			_crow_furnace_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
		elif _crow_umbra:
			_crow_shadow_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
		elif _crow:
			_crow_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
		elif _serpent:
			_serpent_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
		elif _cavalier:
			_cavalier_charge(muzzle, smoothstep(3, float(spec["release"]), frame), str(spec["gene"]))
		elif str(spec["gene"]) == "Pyro":
			_pyro_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
		elif str(spec["gene"]) == "Aqua":
			_aqua_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
			if _diver:
				_diver_charge(muzzle, smoothstep(3, float(spec["release"]), frame), "Aqua")
		elif _king:
			_king_charge(muzzle, smoothstep(3, float(spec["release"]), frame), str(spec["gene"]))
		elif _diver:
			_diver_charge(muzzle, smoothstep(3, float(spec["release"]), frame), str(spec["gene"]))
		elif _grave:
			_grave_charge(muzzle, smoothstep(3, float(spec["release"]), frame), str(spec["gene"]))
		elif _aether:
			_aether_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
		elif _umbra:
			_umbra_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
		elif _mecha:
			_mecha_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
		elif _prism:
			_prism_charge(muzzle, smoothstep(3, float(spec["release"]), frame))
	_role = "travel"
	if _crow_pyro and seconds >= release:
		_crow_furnace_floor(context["feet"], seconds - release)
	if _serpent and str(spec["gene"]) == "Pyro" and seconds >= release:
		_serpent_breath_floor(context["feet"], seconds - release)
	if _serpent_dark and seconds >= release:
		_serpent_black_floor(context["feet"], seconds - release)
	if _serpent_aether and seconds >= release:
		_serpent_celestial_floor(context["feet"], seconds - release)
	if str(context["identity"]) == "Aqua" and str(spec.get("vfx_style", "")) == "aqua_tidal_surge" and seconds >= release:
		_aqua_tidal_floor(context["feet"], seconds - release)
	if str(context["identity"]) == "Pyro" and str(spec.get("vfx_style", "")) == "pyro_cinder_cast" and seconds >= release:
		_pyro_cinder_floor(context["feet"], seconds - release)
	if _aether and str(spec.get("vfx_style", "")) == "aether_celestial_gale" and seconds >= release:
		_aether_gale_floor(context["feet"], seconds - release)
	if _umbra and str(spec.get("vfx_style", "")) == "umbra_abyssal_maw" and seconds >= release:
		_umbra_maw_floor(context["feet"], seconds - release)
	if _prism and str(spec.get("vfx_style", "")) == "prism_spectrum_fracture" and seconds >= release:
		_prism_fracture_floor(context["feet"], seconds - release)
	if _grave and str(spec.get("vfx_style", "")) == "gravebound_grasp" and seconds >= release:
		_grave_grasp_floor(context["feet"], seconds - release)
	if _diver and str(spec.get("vfx_style", "")) == "diver_hadal_grasp" and seconds >= release:
		_diver_hadal_floor(context["feet"], seconds - release)
	if _diver and str(spec.get("vfx_style", "")) == "diver_pressure_jet" and seconds >= release:
		_diver_pressure_floor(context["feet"], seconds - release)
	if _king and str(spec.get("vfx_style", "")) == "king_royal_eclipse" and seconds >= release:
		_king_royal_seal(context["feet"], seconds - release)
	if _cavalier and str(spec["gene"]) == "Umbra" and seconds >= release:
		_cavalier_eclipse_floor(context["feet"], seconds - release)
	if _cavalier and str(spec["gene"]) == "Pyro" and seconds >= release:
		_cavalier_hellfire_floor(context["feet"], seconds - release)
	if spec.has("equipment"):
		_blade(spec, frame, tip)
		if _sovereign_cleave:
			_sovereign_cleave_trail(spec, frame, muzzle, direction)
		if _sovereign_aetherfall:
			_sovereign_aether_blade(spec, frame, muzzle, direction)
		if _warden_faultline:
			_warden_fault_trail(spec, frame, muzzle, direction)
		if _warden_skyfall:
			_warden_skyfall_blade(spec, frame, muzzle, direction)
	elif str(spec["gene"]) == "Mecha" and not _crow:
		_punch(spec, frame, tip, direction)
		if _cheester_knuckle:
			_cheester_knuckle_trail(spec, frame, muzzle, direction)
		if _mecha or _diver or _king:
			_mecha_drive(spec, frame, tip, direction)
	if _mecha and str(spec.get("vfx_style", "")) == "mecha_reactor_breaker" and frame >= float(spec["travel_start"]):
		_mecha_breaker_launch(home, seconds - float(spec["travel_start"]) / fps)
	if _diver and str(spec.get("vfx_style", "")) == "diver_piston_breaker":
		if frame >= float(spec["travel_start"]):
			_diver_piston_launch(home, seconds - float(spec["travel_start"]) / fps)
		if frame >= float(spec["trail_start"]) and frame <= float(spec["trail_end"]):
			_diver_piston_arcs(muzzle, direction, frame)
	if _king and str(spec.get("vfx_style", "")) == "king_sovereign_drive":
		if frame >= float(spec["travel_start"]):
			_king_drive_launch(home, seconds - float(spec["travel_start"]) / fps)
		if frame >= float(spec["trail_start"]) and frame <= float(spec["trail_end"]):
			_king_drive_arcs(muzzle, direction, frame)
	if _cavalier and str(spec["gene"]) == "Aether" and frame >= 10 and frame <= 40:
		_cavalier_gallop(context["feet"], direction, frame)
		if frame >= float(spec.get("trail_start", 15)) and frame <= float(spec.get("trail_end", 34)):
			_cavalier_phantom_blade(muzzle, direction, frame)
	if delivery == "ranged" and seconds >= release:
		var until: float = float(spec.get("sustain_end", spec["impact"])) / fps
		var fade: float = clampf((until + 0.18 - seconds) / 0.18, 0, 1)
		var reach: float = clampf((seconds - release) / maxf(0.01, contact - release), 0, 1)
		if fade > 0:
			if _warden_howl:
				_warden_howl_wave(muzzle, target, reach, fade)
			elif _sovereign_voidflame:
				_voidflame(muzzle, muzzle.lerp(target, reach), fade)
				_sovereign_void_stream(muzzle, muzzle.lerp(target, reach), fade)
			elif _serpent_aether:
				_serpent_celestial_surge(muzzle, muzzle.lerp(target, reach), fade)
			elif _serpent_dark:
				if seconds < contact:
					var launch: Vector2 = _socket.call(release, tip)
					_serpent_black_projectile(launch, target, reach)
			elif _crow_pyro:
				_crow_furnace_plume(muzzle, muzzle.lerp(target, reach), fade)
			elif _crow_umbra:
				_crow_shadow_flock(muzzle, muzzle.lerp(target, reach), fade)
			elif _crow and str(spec["gene"]) == "Mecha":
				_crow_discharge(muzzle, muzzle.lerp(target, reach), fade)
			elif _serpent and str(spec["gene"]) == "Pyro":
				_serpent_breath(muzzle, muzzle.lerp(target, reach), fade)
			elif _cavalier and str(spec["gene"]) in ["Pyro", "Umbra"]:
				_cavalier_crescent(muzzle, muzzle.lerp(target, reach), fade, str(spec["gene"]))
				if str(spec["gene"]) == "Umbra":
					_cavalier_eclipse_arc(muzzle.lerp(target, reach), direction, fade)
				else:
					_cavalier_hellfire_sparks(muzzle.lerp(target, reach), direction, fade)
			elif str(spec["gene"]) == "Pyro":
				_pyro_flame(muzzle, muzzle.lerp(target, reach), fade)
				if str(context["identity"]) == "Pyro" and str(spec.get("vfx_style", "")) == "pyro_cinder_cast":
					_pyro_cinder_front(muzzle.lerp(target, reach), direction, fade)
			elif str(spec["gene"]) == "Aqua":
				_aqua_surge(muzzle, muzzle.lerp(target, reach), fade)
				if str(context["identity"]) == "Aqua" and str(spec.get("vfx_style", "")) == "aqua_tidal_surge":
					_aqua_tidal_crest(muzzle.lerp(target, reach), direction, fade)
				if _diver:
					_diver_jet(muzzle, muzzle.lerp(target, reach), fade)
					if str(spec.get("vfx_style", "")) == "diver_pressure_jet":
						_diver_pressure_bubbles(muzzle.lerp(target, reach), direction, fade)
			elif _king and str(spec["gene"]) == "Umbra":
				_grave_surge(muzzle, muzzle.lerp(target, reach), fade)
				_king_eclipse(muzzle, muzzle.lerp(target, reach), fade)
				if str(spec.get("vfx_style", "")) == "king_royal_eclipse":
					_king_royal_fragments(muzzle.lerp(target, reach), direction, fade)
			elif _diver and str(spec["gene"]) == "Umbra":
				_grave_surge(muzzle, muzzle.lerp(target, reach), fade)
				_diver_shadow(muzzle, muzzle.lerp(target, reach), fade)
				if str(spec.get("vfx_style", "")) == "diver_hadal_grasp":
					_diver_hadal_tendrils(muzzle.lerp(target, reach), direction, fade, reach)
			elif _grave and str(spec["gene"]) == "Umbra":
				_grave_surge(muzzle, muzzle.lerp(target, reach), fade)
				if str(spec.get("vfx_style", "")) == "gravebound_grasp":
					_grave_grasp_motes(muzzle.lerp(target, reach), direction, fade)
			elif str(spec.get("vfx_style", "")) == "rift_resonant_rift":
				pass # Rift-specific wave is sampled below.
			elif _aether:
				_aether_gale(muzzle, muzzle.lerp(target, reach), fade)
				if str(spec.get("vfx_style", "")) == "aether_celestial_gale":
					_aether_gale_stars(muzzle.lerp(target, reach), direction, fade)
			elif _umbra:
				_umbra_surge(muzzle, muzzle.lerp(target, reach), fade)
				if str(spec.get("vfx_style", "")) == "umbra_abyssal_maw":
					_umbra_maw_front(muzzle.lerp(target, reach), direction, fade)
			elif _prism:
				_prism_beam(muzzle, muzzle.lerp(target, reach), fade)
				if str(spec.get("vfx_style", "")) == "prism_spectrum_fracture":
					_prism_fracture_shards(muzzle.lerp(target, reach), direction, fade)
			else:
				_voidflame(muzzle, muzzle.lerp(target, reach), fade)
	if delivery == "ground_wave" and seconds >= release:
		if _king_crownfall_clip(spec):
			_king_crownfall_rupture(home, target, release, contact)
		elif _serpent_terra:
			_serpent_fault_wave(home, target, release, contact)
		else:
			_ground_wave(home, target, release, contact)
		if _cheester_rindquake:
			_cheester_rindquake_wave(home, target, release, contact)
		if _sovereign_faultbreaker:
			_sovereign_fault_wave(home, target, release, contact)
		if _terra:
			_terra_faultline(home, target, release, contact)
			if str(spec.get("vfx_style", "")) == "terra_faultline_slam":
				_terra_slam_teeth(home, target, release, contact)
		if _grave and str(spec["gene"]) == "Terra":
			_grave_faultline(home, target, release, contact)
			if str(spec.get("vfx_style", "")) == "grave_tombstone_tremor":
				_grave_tombstones(home, target, release, contact)
		if _cavalier and str(spec["gene"]) == "Terra":
			_king_faultline(home, target, release, contact)
			_cavalier_stampede(home, target, release, contact)
	if delivery == "leap":
		_aerial(context["feet"], home, direction, seconds, float(spec["travel_start"]) / fps, contact)
		if _sovereign_aetherfall and frame >= float(spec["travel_start"]) and frame < float(spec["impact"]):
			_sovereign_aether_ascent(context["feet"], direction, frame, float(spec["travel_start"]), float(spec["impact"]))
		if _warden_skyfall and frame >= float(spec["travel_start"]) and frame < float(spec["impact"]):
			_warden_skyfall_ascent(context["feet"], frame, float(spec["travel_start"]), float(spec["impact"]))
	_role = "impact"
	if seconds >= contact:
		var age: float = seconds - contact
		match str(spec["gene"]):
			"Prism":
				if _sovereign_cleave:
					_sovereign_cleave_impact(target, direction, age)
				elif _prism:
					_prism_impact(target, direction, age)
				else:
					_crystal_impact(target, direction, age)
			"Pyro":
				if _crow_pyro:
					_crow_furnace_impact(target, direction, age)
				elif _serpent:
					_serpent_impact(target, direction, age)
				elif _cavalier:
					_cavalier_impact(target, age, "Pyro")
				else:
					_pyro_impact(target, age)
			"Aqua":
				_aqua_impact(target, age)
				if _diver:
					_diver_impact(target, age, "Aqua")
			"Umbra":
				if _warden_howl:
					_warden_howl_impact(target, direction, age)
				elif _sovereign_voidflame:
					_sovereign_void_impact(target, direction, age, float(spec.get("sustain_end", spec["impact"])) / fps - contact)
				elif _serpent_dark:
					_serpent_black_impact(target, direction, age)
				elif _crow_umbra:
					_crow_shadow_impact(target, direction, age)
				elif _cavalier:
					_cavalier_impact(target, age, "Umbra")
				elif _king:
					_grave_umbra_impact(target, direction, age)
					_king_impact(target, age, "Umbra")
				elif _diver:
					_grave_umbra_impact(target, direction, age)
					_diver_impact(target, age, "Umbra")
				elif _grave:
					_grave_umbra_impact(target, direction, age)
				elif _umbra:
					_umbra_impact(target, direction, age)
				else:
					_fire_impact(target, direction, age, float(spec.get("sustain_end", spec["impact"])) / fps - contact)
			"Aether":
				if _warden_skyfall:
					_warden_skyfall_impact(target, age)
				elif _sovereign_aetherfall:
					_sovereign_aether_impact(target, age)
				elif _serpent_aether:
					_serpent_celestial_impact(target, direction, age)
				elif _cavalier:
					_cavalier_impact(target, age, "Aether")
				elif _aether:
					_aether_impact(target, age)
				else:
					_landing(target, age)
			"Mecha":
				if _crow:
					_crow_impact(target, direction, age)
				else:
					_reactor_impact(target, direction, age)
					if _cheester_knuckle:
						_cheester_knuckle_impact(target, direction, age)
					if _mecha or _diver or _king:
						_mecha_impact(target, direction, age)
					if _mecha and str(spec.get("vfx_style", "")) == "mecha_reactor_breaker":
						_mecha_breaker_impact(target, age)
					if _diver:
						_diver_impact(target, age, "Mecha")
					if _king:
						_king_impact(target, age, "Mecha")
			"Terra":
				if _serpent_terra:
					_serpent_fault_impact(target, age)
				else:
					_earth_impact(target, age)
				if _cheester_rindquake:
					_cheester_rindquake_impact(target, age)
				if _sovereign_faultbreaker:
					_sovereign_fault_impact(target, age)
				if _warden_faultline:
					_warden_fault_impact(target, direction, age)
				if _terra:
					_terra_impact(target, age)
				if _grave:
					_grave_terra_impact(target, age)
				if _king and not _king_crownfall_clip(spec):
					_king_impact(target, age, "Terra")
				if _cavalier:
					_cavalier_impact(target, age, "Terra")
	# Presentation-only, sampled from the same absolute clock as contact.
	# A weapon slash is only used where the authored clip identifies equipment.
	if spec.has("equipment"):
		var trail_start := float(spec.get("trail_start", spec["release"]))
		var trail_end := float(spec.get("trail_end", spec["impact"]))
		if frame >= trail_start and frame < trail_end and trail_end > trail_start:
			var u := (frame - trail_start) / (trail_end - trail_start)
			_stamp("master_slash", muzzle, Vector2(55, 35) * _unit, direction.angle(), Color(_tint.lightened(0.5), sin(u * PI) * 0.23), "add")
	if seconds >= contact and seconds < contact + 0.20:
		var flash := 1.0 - (seconds - contact) / 0.20
		_stamp("master_impact", target, Vector2(48, 32) * _unit, 0.0, Color(_tint.lightened(0.55), flash * 0.22), "add")
	if str(spec.get("vfx_style", "")).begins_with("rift_"):
		_rift_resonance(muzzle, target, release, contact, str(spec["gene"]))
	return _out

# Explicit styles only: existing authored character effects never enter this path.
func _compose_ranged_style(style: String, muzzle: Vector2, target: Vector2, direction: Vector2, release: float, contact: float) -> void:
	var warmup: float = minf(0.35, maxf(0.0, release))
	_role = "windup"
	if warmup > 0.0 and _time >= release - warmup and _time < release:
		var charge: float = clampf((_time - (release - warmup)) / warmup, 0.0, 1.0)
		_stamp("ranged_staff", muzzle, Vector2(58, 32) * _unit * (0.5 + charge * 0.5), -charge * 0.35, Color(1, 1, 1, charge * 0.8), "mix")
	_role = "travel"
	if _time >= release and _time < contact:
		var progress: float = clampf((_time - release) / maxf(0.01, contact - release), 0.0, 1.0)
		var point: Vector2 = muzzle.lerp(target, progress)
		var dimensions := Vector2(100, 44) if style != "ranged_staff" else Vector2(58, 32)
		_stamp(style, point, dimensions * _unit, direction.angle(), Color.WHITE, "mix")
	_role = "impact"
	if _time >= contact and _time < contact + 0.25:
		var age: float = (_time - contact) / 0.25
		var size: float = (35.0 + age * 40.0) * _unit
		_stamp("master_impact", target, Vector2(size, size * 0.7), direction.angle(), Color(_tint.lightened(0.5), (1.0 - age) * 0.65), "add")
		_stamp(style, target, Vector2(size, size * 0.45), direction.angle(), Color(1, 1, 1, (1.0 - age) * 0.8), "mix")

func _palette(gene: String) -> Color:
	match gene:
		"Pyro": return Color("ff7425")
		"Terra": return Color("c69b58") if _terra else Color("e8bc79")
		"Aqua": return Color("35cfee")
		"Prism": return Color("ce94ff")
		"Umbra": return Color("a058ee")
		"Aether": return Color("93edff")
		"Mecha": return Color("57ebff")
		_: return Color("e8bc79")

func _charge(point: Vector2, amount: float, gene: String) -> void:
	var radius: float = (4 + amount * 11) * _unit
	_light(point, radius * 3.3, _tint, amount * 0.32)
	_stamp("flare", point, Vector2.ONE * radius * 1.8, _time * 0.6, Color(_tint.lightened(0.5), amount * 0.55), "add")
	var count: int = 10 if gene == "Mecha" else 7
	for i in range(count):
		var seed: float = float(i)
		var angle: float = seed * TAU / count + _time * (1.2 if gene == "Mecha" else -0.7)
		var progress: float = fposmod(_time * 1.1 + seed * 0.173, 1)
		var distance: float = lerpf(28, 9, progress) * _unit
		var at: Vector2 = point + Vector2.from_angle(angle) * distance
		_streak(at, at + Vector2.from_angle(angle) * (4 + 3 * amount) * _unit, _tint, amount * sin(progress * PI) * 0.75, 1.2 * _unit)
	if gene == "Mecha":
		_arc(point, radius * 1.25, _time, _time + TAU * 0.82, _tint, amount * 0.75, _unit, 1)
		for i in range(3):
			_electric(point + Vector2.from_angle(i * TAU / 3 + _time) * radius * 1.8, point, amount * 0.7, i)

func _blade(spec: Dictionary, frame: float, tip: Vector2) -> void:
	var start: float = float(spec.get("trail_start", spec["release"]))
	var end: float = float(spec.get("trail_end", spec["impact"]))
	if frame <= start or frame > end + 5:
		return
	var fps: float = float(spec["fps"])
	var now: float = minf(frame, end) / fps
	var begin: float = maxf(start / fps, now - 0.19)
	if now - begin < 0.0001:
		return
	var fade: float = 1 - clampf((frame - end) / 5, 0, 1)
	var previous_outer: Vector2 = _socket.call(begin, tip)
	var previous_inner: Vector2 = _socket.call(begin, tip * 0.14)
	# Twelve trail slices retain the sweep while avoiding 20 extra rig socket samples per redraw.
	for i in range(1, 13):
		var u: float = float(i) / 12
		var at: float = lerpf(begin, now, u)
		var outer: Vector2 = _socket.call(at, tip)
		var inner: Vector2 = _socket.call(at, tip * 0.14)
		var color: Color = _tint.lerp(Color("86eaff"), u * 0.65)
		var alpha: float = fade * u * u
		_triangle(previous_inner, previous_outer, outer, Color(color, 0), Color(color, alpha * 0.26), Color(color, alpha * 0.26))
		_triangle(previous_inner, outer, inner, Color(color, 0), Color(color, alpha * 0.26), Color(color, 0))
		# Narrow luminous edge; the broad sweep remains translucent over the body.
		_line(PackedVector2Array([previous_outer, outer]), Color(color, alpha * 0.6), 5 * _unit, "add")
		_line(PackedVector2Array([previous_outer, outer]), Color(Color("eefaff"), alpha * 0.9), 1.25 * _unit, "add")
		if i % 5 == 0:
			var drift: Vector2 = (outer - inner).normalized().orthogonal() * (1 - u) * 8 * _unit
			_diamond(outer + drift, Vector2(1.6, 4.2) * _unit * u, at * 6, Color(color, fade * 0.6), false)
		previous_inner = inner
		previous_outer = outer
	_light(previous_outer, 24 * _unit, _tint, fade * 0.24)
	_stamp("flare", previous_outer, Vector2(22, 22) * _unit, now * 3, Color(Color("e5faff"), fade * 0.65), "add")

func _punch(spec: Dictionary, frame: float, tip: Vector2, direction: Vector2) -> void:
	var start: float = float(spec["trail_start"])
	var end: float = float(spec["trail_end"])
	if frame < start or frame > end + 3:
		return
	var fade: float = 1 - clampf((frame - end) / 3, 0, 1)
	var fist: Vector2 = _socket.call(_time, tip)
	var normal: Vector2 = direction.orthogonal()
	for i in range(7):
		var offset: float = (float(i) - 3) * 3 * _unit
		var length: float = (25 + 15 * sin(i * 4.1)) * _unit
		_streak(fist + normal * offset - direction * length, fist + normal * offset, _tint, fade * 0.6, (2 if i == 3 else 1) * _unit)
	_arc(fist, 13 * _unit, direction.angle() - 1.2, direction.angle() + 1.2, Color("d8fbff"), fade * 0.75, 1.6 * _unit, 1)
	_light(fist, 35 * _unit, _tint, fade * 0.3)

# Warm flame and embers are sampled from the same absolute attack clock.
# Aqua is a rolling torrent with foamy crests, bubbles and a broad splash.
# Every packet is a pure function of the shared attack/scrub time.
# Aether's celestial gale: wide transparent wind bands, stars and drifting
# filaments, all reconstructed from the same time used by body and impact.
# Umbra's own Abyssal Maw. Smoke stays in the alpha batch; violet edges and
# core accents use the additive batch. Everything derives from sampled time.
# Mecha's heavier reactor punch, identity-scoped so Cheester stays unchanged.
# All rings, lightning and fragments are pure sampled-clock packets.
# Prism base mutant's own rainbow beam; the Sovereign keeps its existing move.
# Each bounded render packet is derived from the shared absolute attack clock.
func _prism_charge(point: Vector2, amount: float) -> void:
	_light(point, (55.0 + amount * 115.0) * _unit, Color("d1e9ff"), amount * .35)
	_stamp("flare", point, Vector2.ONE * (30.0 + amount * 52.0) * _unit, _time, Color(Color("ffffff"), amount * .75), "add")
	for ring in range(6):
		var color := Color.from_hsv(float(ring) / 6.0, .68, 1.0)
		var rotation: float = _time * (1.5 if ring % 2 == 0 else -1.2)
		_arc(point, (13.0 + ring * 6.0 + amount * 12.0) * _unit, rotation, rotation + TAU * .72, color, amount * .58, 1.8 * _unit, .8)
	for i in range(12):
		var phase: float = fposmod(_time * 1.0 + i / 12.0, 1.0)
		var angle: float = i * TAU / 12.0 + _time * 1.4
		var at: Vector2 = point + Vector2.from_angle(angle) * (50.0 - 30.0 * phase) * _unit
		_diamond(at, Vector2(2.0, 5.0) * _unit, angle, Color(Color.from_hsv(float(i) / 12.0, .6, 1.0), amount * sin(phase * PI) * .7), true)

# Spectrum Fracture: clip-scoped release ring and sampled beam-front shards.
func _prism_fracture_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (25.0 + age * (115.0 + float(ring) * 25.0)) * _unit
		for segment in range(8):
			var points := PackedVector2Array()
			for i in range(7):
				var angle: float = float(segment) * TAU / 8.0 + float(i) * .09 + age * .3
				points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
			var color := Color.from_hsv(float(segment) / 8.0, .65, 1.0, fade * .6)
			_line(points, color, (3.2 - float(ring) * .5) * _unit, "add")

func _prism_fracture_shards(point: Vector2, direction: Vector2, opacity: float) -> void:
	var normal: Vector2 = direction.orthogonal()
	for i in range(14):
		var phase: float = fposmod(_time * 1.1 + float(i) * .19, 1.0)
		var at: Vector2 = point - direction * phase * 90.0 * _unit + normal * sin(float(i) * 2.1 + _time * 4.0) * (10.0 + phase * 30.0) * _unit
		var color := Color.from_hsv(float(i) / 14.0, .65, 1.0, opacity * (1.0 - phase) * .8)
		_diamond(at, Vector2(3.5, 11.0) * _unit * (1.0 - phase * .5), direction.angle() + _time, color, true)

func _prism_beam(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length() < _unit:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	for strand in range(5):
		var previous_a := Vector2.ZERO
		var previous_b := Vector2.ZERO
		var color := Color.from_hsv(float(strand) / 5.0, .68, 1.0)
		for i in range(15):
			var u: float = float(i) / 14.0
			var spread: float = (strand - 2.0) * (4.0 + u * 9.0) * _unit
			var wave: float = sin(u * 13.0 - _time * 7.0 + strand * 1.3) * (2.0 + u * 7.0) * _unit
			var center: Vector2 = start.lerp(end, u) + normal * (spread + wave)
			var width: float = (4.0 + u * 7.0) * _unit
			var a: Vector2 = center + normal * width
			var b: Vector2 = center - normal * width
			if i > 0:
				var edge := Color(color, opacity * .14)
				var inner := Color(color.lightened(.4), opacity * .3)
				_triangle(previous_a, previous_b, a, edge, inner, edge)
				_triangle(previous_b, b, a, inner, inner, edge)
				_line(PackedVector2Array([previous_a, a]), Color(color.lightened(.5), opacity * .52), 1.5 * _unit, "add")
			previous_a = a
			previous_b = b
	for i in range(18):
		var phase: float = fposmod(_time * 1.35 + i * .137, 1.0)
		var at: Vector2 = start.lerp(end, phase) + normal * sin(i * 4.1 + _time * 4.0) * (8.0 + phase * 42.0) * _unit
		var color := Color.from_hsv(float(i) / 18.0, .65, 1.0)
		_diamond(at, Vector2(2.0, 5.0) * _unit, _time + i, Color(color, opacity * sin(phase * PI) * .75), true)
	_light(end, 105.0 * _unit, Color("cceaff"), opacity * .25)

func _prism_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, .9)
	if fade <= 0.0:
		return
	_light(point, (110.0 + age * 90.0) * _unit, Color("e2edff"), fade * .38)
	if age < .28:
		_stamp("flare", point, Vector2.ONE * (80.0 + age * 95.0) * _unit, direction.angle(), Color(Color("ffffff"), _fade(age, .28) * .82), "add")
	for ring in range(6):
		var color := Color.from_hsv(float(ring) / 6.0, .66, 1.0)
		_arc(point, (12.0 + age * (90.0 + ring * 15.0)) * _unit, age * (1.0 + ring * .3), age * (1.0 + ring * .3) + TAU * .82, color, fade * .62, 1.7 * _unit, .8)
	for i in range(24):
		var ray := Vector2.from_angle(i * TAU / 24.0 + _hash(i) * .3)
		var at: Vector2 = point + ray * age * (50.0 + _hash(i + 10) * 110.0) * _unit + Vector2(0, age * age * 35.0) * _unit
		var color := Color.from_hsv(float(i) / 24.0, .62, 1.0)
		_diamond(at, Vector2(2.4, 6.0) * _unit * fade, age * 4.0 + i, Color(color, fade * .8), true)

func _mecha_charge(point: Vector2, amount: float) -> void:
	_light(point, (55.0 + amount * 105.0) * _unit, Color("57eaff"), amount * .4)
	_stamp("glow", point, Vector2.ONE * (32.0 + amount * 50.0) * _unit, 0.0, Color(Color("2dd8ff"), amount * .48), "add")
	for i in range(3):
		var rotation: float = _time * (2.0 if i % 2 == 0 else -1.6)
		_arc(point, (17.0 + i * 10.0 + amount * 14.0) * _unit, rotation, rotation + TAU * .78, Color("b5faff"), amount * .65, (1.4 + amount) * _unit, .82)
	for i in range(8):
		var angle: float = i * TAU / 8.0 + _time * 2.0
		var at: Vector2 = point + Vector2.from_angle(angle) * (35.0 + amount * 20.0) * _unit
		_electric(at, point, amount * .6, i)

# Reactor Breaker: launch ring at home and geometric target-contact burst.
func _mecha_breaker_launch(home: Vector2, age: float) -> void:
	var fade: float = _fade(age, .7)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (20.0 + age * (100.0 + float(ring) * 30.0)) * _unit
		var points := PackedVector2Array()
		for i in range(33):
			var angle: float = float(i) * TAU / 32.0
			points.append(home + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("66eaff"), fade * (.6 - float(ring) * .1)), (3.0 - float(ring) * .5) * _unit, "add")

func _mecha_breaker_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (20.0 + age * (140.0 + float(ring) * 30.0)) * _unit
		var points := PackedVector2Array()
		for i in range(7):
			var angle: float = float(i) * TAU / 6.0 + age * .5
			points.append(point + Vector2.from_angle(angle) * radius)
		_line(points, Color(Color("a9f9ff"), fade * (.7 - float(ring) * .12)), (3.5 - float(ring) * .5) * _unit, "add")
	for i in range(16):
		var angle: float = float(i) * TAU / 16.0
		var at: Vector2 = point + Vector2.from_angle(angle) * (20.0 + age * (100.0 + float(i % 4) * 30.0)) * _unit
		_diamond(at, Vector2(3.0, 9.0) * _unit * fade, angle, Color(Color("68eaff"), fade * .75), true)

func _mecha_drive(spec: Dictionary, frame: float, tip: Vector2, direction: Vector2) -> void:
	var start: float = float(spec["trail_start"])
	var end: float = float(spec["trail_end"])
	if frame < start or frame > end + 5.0:
		return
	var fade: float = 1.0 - clampf((frame - end) / 5.0, 0.0, 1.0)
	var fist: Vector2 = _socket.call(_time, tip)
	var normal: Vector2 = direction.orthogonal()
	for i in range(12):
		var offset: float = (i - 5.5) * 6.0 * _unit
		var length: float = (45.0 + 35.0 * _hash(i)) * _unit
		_streak(fist + normal * offset - direction * length, fist + normal * offset, Color("a6f8ff"), fade * .68, (1.4 + _hash(i)) * _unit)
	for ring in range(3):
		_arc(fist - direction * ring * 12.0 * _unit, (15.0 + ring * 9.0) * _unit, direction.angle() - 1.35, direction.angle() + 1.35, Color("cbfcff"), fade * .6, (2.0 - ring * .3) * _unit, .8)
	for i in range(4):
		var angle: float = _time * 5.0 + i * TAU / 4.0
		_electric(fist + Vector2.from_angle(angle) * 32.0 * _unit, fist, fade * .5, i + 30)
	_light(fist, 105.0 * _unit, Color("5deaff"), fade * .3)

func _mecha_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, .75)
	if fade <= 0.0:
		return
	_light(point, (110.0 + age * 90.0) * _unit, Color("70edff"), fade * .38)
	if age < .25:
		_stamp("flare", point, Vector2.ONE * (80.0 + age * 90.0) * _unit, direction.angle(), Color(Color("efffff"), _fade(age, .25) * .85), "add")
	for ring in range(3):
		_arc(point, (15.0 + age * (100.0 + ring * 30.0)) * _unit, direction.angle() - 1.5, direction.angle() + 1.5, Color("aff9ff"), fade * .65, (2.5 - ring * .5) * _unit, .8)
	for i in range(20):
		var angle: float = direction.angle() + (_hash(i + 40) - .5) * 3.3
		var velocity: Vector2 = Vector2.from_angle(angle) * (70.0 + _hash(i + 60) * 120.0) * _unit
		var at: Vector2 = point + velocity * age + Vector2(0, age * age * 80.0) * _unit
		_streak(at - velocity.normalized() * (8.0 + fade * 12.0) * _unit, at, Color("d1ffff"), fade * .8, (1.4 + _hash(i)) * _unit)
		if i % 4 == 0:
			_diamond(at, Vector2(3.0, 5.0) * _unit * fade, age * 3.0 + i, Color(Color("a7afb4"), fade * .75), true)

func _umbra_charge(point: Vector2, charge: float) -> void:
	_light(point, (55.0 + 115.0 * charge) * _unit, Color("8c31cc"), charge * .35)
	_stamp("smoke", point, Vector2.ONE * (35.0 + 65.0 * charge) * _unit, _time * .7, Color(Color("251333"), charge * .65), "mix")
	_stamp("glow", point, Vector2.ONE * (25.0 + 42.0 * charge) * _unit, 0.0, Color(Color("b236ff"), charge * .55), "add")
	for ring in range(3):
		var rotation: float = _time * (1.5 if ring % 2 == 0 else -1.1)
		_arc(point, (18.0 + 10.0 * ring + 18.0 * charge) * _unit, rotation, rotation + PI * 1.6, Color("c77fff"), charge * .55, (1.5 + charge) * _unit, .75)
	for i in range(12):
		var phase: float = fposmod(_time * 1.2 + i / 12.0, 1.0)
		var angle: float = i * TAU / 12.0 - _time * 1.7
		var at: Vector2 = point + Vector2.from_angle(angle) * (50.0 - 32.0 * phase) * _unit
		_streak(at, at.lerp(point, .25), Color("e3adff"), charge * sin(phase * PI) * .75, 1.6 * _unit)

# Abyssal Maw: release halo and sampled jaw-like surge-front arcs.
func _umbra_maw_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (22.0 + age * (110.0 + float(ring) * 30.0)) * _unit
		var points := PackedVector2Array()
		for i in range(33):
			var angle: float = float(i) * TAU / 32.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("ad65d9"), fade * (.6 - float(ring) * .1)), (3.0 - float(ring) * .5) * _unit, "add")

func _umbra_maw_front(point: Vector2, direction: Vector2, opacity: float) -> void:
	var normal: Vector2 = direction.orthogonal()
	for jaw in range(2):
		var sign_value: float = -1.0 if jaw == 0 else 1.0
		var points := PackedVector2Array()
		for i in range(13):
			var u: float = float(i) / 12.0
			points.append(point + normal * sign_value * sin(u * PI) * 48.0 * _unit - direction * (1.0 - u) * 80.0 * _unit)
		_line(points, Color(Color("d5a0ef"), opacity * .75), 3.5 * _unit, "add")
	for i in range(14):
		var phase: float = fposmod(_time * 1.1 + float(i) * .17, 1.0)
		var at: Vector2 = point - direction * phase * 85.0 * _unit + normal * sin(float(i) * 2.1 + _time * 3.0) * (12.0 + phase * 36.0) * _unit
		_diamond(at, Vector2(3.0, 8.0) * _unit * (1.0 - phase * .5), _time + float(i), Color(Color("c995e8"), opacity * (1.0 - phase) * .8), true)

func _umbra_surge(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length() < _unit:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	for i in range(22):
		var u: float = fposmod(_time * 1.3 + float(i) / 22.0, 1.0)
		var alpha: float = opacity * sin(u * PI)
		var curl: float = sin(i * 3.7 + _time * 6.0) * (8.0 + u * 28.0) * _unit
		var point: Vector2 = start.lerp(end, u) + normal * curl
		var size: float = (1.0 + u * 1.15) * _unit
		_stamp("smoke", point, Vector2(62, 52) * size, i + _time * .8, Color(Color("21142f"), alpha * .58), "mix")
		_stamp("glow", point, Vector2(55, 38) * size, direction.angle(), Color(Color("63239a"), alpha * .27), "add")
		if i % 2 == 0:
			_streak(point, point - direction * (12.0 + 20.0 * u) * _unit, Color("d39aff"), alpha * .65, 1.8 * _unit)
	for strand in range(2):
		var previous := Vector2.ZERO
		for i in range(25):
			var u: float = float(i) / 24.0
			var wave: float = sin(u * 17.0 - _time * 8.0 + strand * PI) * (10.0 + u * 35.0) * _unit
			var point: Vector2 = start.lerp(end, u) + normal * wave
			if i > 0:
				_line(PackedVector2Array([previous, point]), Color(Color("bc74f2"), opacity * .48 * sin(u * PI)), 2.0 * _unit, "add")
			previous = point
	_light(end, 115.0 * _unit, Color("9b40dc"), opacity * .28)

func _umbra_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, .85)
	if fade <= 0.0:
		return
	_light(point, (100.0 + age * 90.0) * _unit, Color("a44be3"), fade * .38)
	if age < .28:
		_stamp("flare", point, Vector2.ONE * (75.0 + age * 95.0) * _unit, age * 2.0, Color(Color("f0ceff"), _fade(age, .28) * .75), "add")
	for ring in range(3):
		_arc(point, (14.0 + age * (90.0 + ring * 30.0)) * _unit, age * (1.0 + ring), age * (1.0 + ring) + TAU * .8, Color("be75e8"), fade * .6, (1.5 + ring * .5) * _unit, 1.0 - ring * .2)
	for i in range(18):
		var ray: Vector2 = Vector2.from_angle(i * TAU / 18.0 + _hash(i) * .25)
		var at: Vector2 = point + ray * age * (45.0 + _hash(i + 10) * 100.0) * _unit
		_diamond(at, Vector2(2.2, 5.0) * _unit * fade, age * 4.0 + i, Color(Color("c885f1"), fade * .8), false)
		if i % 3 == 0:
			_stamp("smoke", at, Vector2.ONE * (20.0 + age * 34.0) * _unit, age + i, Color(Color("2e1b3a"), fade * .35), "mix")

func _aether_charge(point: Vector2, charge: float) -> void:
	_light(point, (60.0 + charge * 110.0) * _unit, Color("8acfff"), charge * .34)
	_stamp("flare", point, Vector2.ONE * (30.0 + charge * 45.0) * _unit, _time * .8, Color(Color("f2fdff"), charge * .7), "add")
	for i in range(3):
		var rotation: float = _time * (1.6 if i % 2 == 0 else -1.3)
		_arc(point, (16.0 + i * 10.0 + charge * 15.0) * _unit, rotation, rotation + PI * 1.65, Color("bfefff"), charge * .6, (1.4 + charge) * _unit, .7)
	for i in range(12):
		var phase: float = fposmod(_time * 1.1 + i / 12.0, 1.0)
		var angle: float = i * TAU / 12.0 - _time * 1.5
		var at: Vector2 = point + Vector2.from_angle(angle) * (46.0 - 28.0 * phase) * _unit
		_stamp("flare", at, Vector2.ONE * (5.0 + charge * 7.0) * _unit, angle, Color(Color("e7faff"), charge * sin(phase * PI) * .65), "add")

# Celestial Gale: release halo and sampled wave-front stars.
func _aether_gale_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (22.0 + age * (110.0 + float(ring) * 30.0)) * _unit
		var points := PackedVector2Array()
		for i in range(33):
			var angle: float = float(i) * TAU / 32.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("bcecff"), fade * (.6 - float(ring) * .1)), (3.0 - float(ring) * .5) * _unit, "add")

func _aether_gale_stars(point: Vector2, direction: Vector2, opacity: float) -> void:
	var normal: Vector2 = direction.orthogonal()
	for arc in range(3):
		var points := PackedVector2Array()
		for i in range(13):
			var u: float = float(i) / 12.0 * 2.0 - 1.0
			points.append(point + normal * u * (36.0 + float(arc) * 13.0) * _unit - direction * (float(arc) * 15.0 + u * u * 18.0) * _unit)
		_line(points, Color(Color("e4faff"), opacity * (.7 - float(arc) * .12)), (3.0 - float(arc) * .5) * _unit, "add")
	for i in range(14):
		var phase: float = fposmod(_time * 1.1 + float(i) * .17, 1.0)
		var at: Vector2 = point - direction * phase * 80.0 * _unit + normal * sin(float(i) * 2.1 + _time * 3.0) * (12.0 + phase * 36.0) * _unit
		_diamond(at, Vector2(3.0, 8.0) * _unit * (1.0 - phase * .5), _time + float(i), Color(Color("d7f4ff"), opacity * (1.0 - phase) * .8), true)

func _aether_gale(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length() < _unit:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	# Three independent broad ribbons with an illuminated thin crest.
	for strand in range(3):
		var previous_a := Vector2.ZERO
		var previous_b := Vector2.ZERO
		for i in range(25):
			var u: float = float(i) / 24.0
			var sweep: float = sin(u * 15.0 - _time * 8.0 + strand * 2.1) * (7.0 + u * 23.0) * _unit
			var center: Vector2 = start.lerp(end, u) + normal * (sweep + (strand - 1.0) * 17.0 * u * _unit)
			var width: float = (5.0 + u * 17.0) * _unit
			var a: Vector2 = center + normal * width
			var b: Vector2 = center - normal * width
			if i > 0:
				var edge := Color(.35, .7, 1.0, opacity * .12)
				var glow := Color(.72, .94, 1.0, opacity * .24)
				_triangle(previous_a, previous_b, a, edge, glow, edge)
				_triangle(previous_b, b, a, glow, glow, edge)
				_line(PackedVector2Array([previous_a, a]), Color(Color("d6f6ff"), opacity * .55), 1.8 * _unit, "add")
			previous_a = a
			previous_b = b
			if i % 8 == 0:
				_stamp("glow", center, Vector2.ONE * (20.0 + u * 35.0) * _unit, 0.0, Color(Color("80d8ff"), opacity * .18), "add")
	for i in range(18):
		var phase: float = fposmod(_time * 1.3 + i * .137, 1.0)
		var position: Vector2 = start.lerp(end, phase) + normal * sin(i * 4.0 + _time * 4.0) * (8.0 + phase * 45.0) * _unit
		_stamp("flare", position, Vector2.ONE * (6.0 + 5.0 * _hash(i)) * _unit, _time + i, Color(Color("f0fdff"), opacity * sin(phase * PI) * .8), "add")
	_light(end, 95.0 * _unit, Color("8cdcff"), opacity * .28)

func _aether_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, .9)
	if fade <= 0.0:
		return
	_light(point, (105.0 + age * 90.0) * _unit, Color("b7eaff"), fade * .4)
	if age < .3:
		_stamp("flare", point, Vector2.ONE * (75.0 + age * 95.0) * _unit, age * 2.0, Color(Color("effdff"), _fade(age, .3) * .8), "add")
	for i in range(3):
		_arc(point, (12.0 + age * (100.0 + i * 25.0)) * _unit, age * (1.0 + i), age * (1.0 + i) + TAU * .8, Color("c7f4ff"), fade * .65, (1.4 + i * .5) * _unit, 1.0 - i * .18)
	for i in range(20):
		var direction := Vector2.from_angle(i * TAU / 20.0 + _hash(i) * .25)
		var at: Vector2 = point + direction * age * (45.0 + _hash(i + 10) * 95.0) * _unit + Vector2(0, -age * age * 12.0) * _unit
		_stamp("flare", at, Vector2.ONE * (5.0 + _hash(i) * 8.0) * _unit, age + i, Color(Color("effdff"), fade * .7), "add")

func _aqua_charge(point: Vector2, charge: float) -> void:
	_light(point, (45.0 + 95.0 * charge) * _unit, Color("35cfee"), charge * .38)
	for ring in range(3):
		var radius: float = (10.0 + ring * 8.0 + charge * 14.0) * _unit
		_arc(point, radius, _time * (2.0 if ring % 2 == 0 else -2.0), _time * (2.0 if ring % 2 == 0 else -2.0) + PI * 1.55, Color("b8faff"), charge * .6, (1.5 + charge) * _unit, .75)
	for i in range(8):
		var phase: float = fposmod(_time * 1.2 + i * .125, 1.0)
		var angle: float = i * TAU / 8.0 + _time * 2.0
		var at: Vector2 = point + Vector2.from_angle(angle) * (30.0 - phase * 18.0) * _unit
		_stamp("glow", at, Vector2.ONE * (5.0 + charge * 5.0) * _unit, 0.0, Color(Color("aef9ff"), charge * sin(phase * PI) * .7), "add")

# Tidal Surge: actor-floor ripples and foam at the sampled wave front.
func _aqua_tidal_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .75)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (20.0 + age * (105.0 + float(ring) * 35.0)) * _unit
		var points := PackedVector2Array()
		for i in range(33):
			var angle: float = float(i) * TAU / 32.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("81edff"), fade * (.65 - float(ring) * .12)), (3.5 - float(ring) * .6) * _unit, "add")

func _aqua_tidal_crest(point: Vector2, direction: Vector2, opacity: float) -> void:
	var normal: Vector2 = direction.orthogonal()
	for crest in range(3):
		var points := PackedVector2Array()
		for i in range(13):
			var u: float = float(i) / 12.0 * 2.0 - 1.0
			var at: Vector2 = point + normal * u * (36.0 + float(crest) * 13.0) * _unit - direction * (float(crest) * 14.0 + u * u * 18.0) * _unit
			points.append(at)
		_line(points, Color(Color("d9ffff"), opacity * (.75 - float(crest) * .14)), (3.5 - float(crest) * .6) * _unit, "add")
	for i in range(14):
		var phase: float = fposmod(_time * 1.3 + float(i) * .17, 1.0)
		var at: Vector2 = point - direction * phase * 75.0 * _unit + normal * sin(float(i) * 2.3 + _time * 3.0) * (12.0 + phase * 37.0) * _unit
		_diamond(at, Vector2(2.5, 6.0) * _unit * (1.0 - phase * .5), direction.angle(), Color(Color("b9fbff"), opacity * (1.0 - phase) * .8), true)

func _aqua_surge(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length() < _unit:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	var previous_left := Vector2.ZERO
	var previous_right := Vector2.ZERO
	for i in range(25):
		var u: float = float(i) / 24.0
		var width: float = (14.0 + 34.0 * u) * _unit
		var wave: float = (sin(u * 18.0 - _time * 11.0) * 7.0 + sin(u * 33.0 + _time * 7.0) * 3.0) * _unit * u
		var center: Vector2 = start.lerp(end, u) + normal * wave
		var left: Vector2 = center + normal * width
		var right: Vector2 = center - normal * width
		if i > 0:
			var edge := Color(.04, .5, .72, .42 * opacity)
			var middle := Color(.25, .85, .95, .5 * opacity)
			_triangle(previous_left, previous_right, left, edge, middle, middle)
			_triangle(previous_right, right, left, middle, edge, middle)
			_line(PackedVector2Array([previous_left, left]), Color(Color("bffaff"), opacity * .68), 2.4 * _unit, "add")
			_line(PackedVector2Array([previous_right, right]), Color(Color("66e2f5"), opacity * .58), 2.0 * _unit, "add")
		previous_left = left
		previous_right = right
		if i % 3 == 0:
			_stamp("glow", center, Vector2.ONE * (16.0 + u * 25.0) * _unit, 0.0, Color(Color("d9ffff"), opacity * .22), "add")
	for i in range(16):
		var phase: float = fposmod(_time * 1.7 + i * .083, 1.0)
		var u: float = fposmod(phase + i * .17, 1.0)
		var spread: float = (_hash(i) - .5) * (22.0 + 75.0 * u) * _unit
		var point: Vector2 = start.lerp(end, u) + normal * spread
		_streak(point, point - direction * (8.0 + u * 15.0) * _unit, Color("d8ffff"), opacity * sin(phase * PI) * .75, 1.6 * _unit)
	_light(end, 110.0 * _unit, Color("39c7ec"), opacity * .3)

func _aqua_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, .85)
	if fade <= 0: return
	_light(point, (90.0 + age * 90.0) * _unit, Color("6deaff"), fade * .38)
	_broken_ring(point, (12.0 + age * 120.0) * _unit, .65, Color("b9faff"), fade * .7, 2.8 * _unit)
	_broken_ring(point, (5.0 + age * 75.0) * _unit, .8, Color("2ba9da"), fade * .65, 3.5 * _unit)
	for i in range(22):
		var angle: float = -PI + float(i) / 21.0 * PI
		var speed: float = (55.0 + _hash(i + 11) * 95.0) * _unit
		var position: Vector2 = point + Vector2.from_angle(angle) * speed * age + Vector2(0, 100.0 * age * age) * _unit
		_streak(position, position + Vector2(0, 8.0 + 8.0 * age) * _unit, Color("b7fbff"), fade * .85, (1.5 + _hash(i) * 2.0) * _unit)
		if i % 4 == 0:
			_stamp("glow", position, Vector2.ONE * 11.0 * _unit, 0.0, Color(Color("e4ffff"), fade * .35), "add")

# Cinder Cast: attacker-foot release rings and moving plume-front cinders.
func _pyro_cinder_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (25.0 + age * (105.0 + float(ring) * 35.0)) * _unit
		var points := PackedVector2Array()
		for i in range(33):
			var angle: float = float(i) * TAU / 32.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("ff8431"), fade * (.62 - float(ring) * .1)), (3.0 - float(ring) * .5) * _unit, "add")

func _pyro_cinder_front(point: Vector2, direction: Vector2, opacity: float) -> void:
	var normal: Vector2 = direction.orthogonal()
	for arc in range(3):
		var angle: float = direction.angle() + _time * (1.1 if arc % 2 == 0 else -1.1) + float(arc)
		_arc(point, (22.0 + float(arc) * 17.0) * _unit, angle, angle + PI * 1.3, Color("ffc25b") if arc == 1 else Color("ff5e14"), opacity * .65, (3.5 - float(arc) * .5) * _unit, 1.0)
	for i in range(16):
		var phase: float = fposmod(_time * 1.25 + float(i) / 16.0, 1.0)
		var at: Vector2 = point - direction * phase * 85.0 * _unit + normal * sin(float(i) * 2.2 + _time * 4.0) * (12.0 + phase * 32.0) * _unit
		_streak(at, at - direction * (10.0 + phase * 20.0) * _unit, Color("ffdc78"), opacity * (1.0 - phase) * .85, 2.0 * _unit)

func _pyro_charge(point: Vector2, charge: float) -> void:
	var pulse: float = 0.88 + 0.12 * sin(_time * 17.0)
	_light(point, (48.0 + 90.0 * charge) * _unit, Color("ff5a10"), charge * 0.4)
	_stamp("glow", point, Vector2.ONE * (30.0 + 50.0 * charge) * _unit * pulse, 0.0, Color(Color("ff6a09"), charge * 0.55), "add")
	_stamp("flare", point, Vector2.ONE * (16.0 + 36.0 * charge) * _unit, _time, Color(Color("fff0a1"), charge * 0.65), "add")
	for i in range(9):
		var angle: float = i * TAU / 9.0 + _time * 2.0
		var distance: float = (30.0 + 20.0 * charge) * _unit
		var at: Vector2 = point + Vector2.from_angle(angle) * distance
		_streak(at, at.lerp(point, 0.42), Color("ffc85a"), charge * 0.75, 1.7 * _unit)

func _pyro_flame(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length() < _unit:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	# A wide, rolling plume and hot core, not a narrow laser. All billows are
	# sampled from the attack clock, including while paused or scrubbed.
	for i in range(24):
		var u: float = fposmod(_time * 1.35 + float(i) / 24.0, 1.0)
		var envelope: float = sin(u * PI)
		var curl: float = sin(i * 3.7 + _time * 7.0) * (8.0 + 20.0 * u) * _unit
		var point: Vector2 = start.lerp(end, u) + normal * curl
		var alpha: float = opacity * envelope
		var size: float = (1.1 + u * 0.9) * _unit
		_stamp("smoke", point, Vector2(56, 43) * size, _time * 0.7 + i, Color(Color("542312"), alpha * 0.31), "mix")
		_stamp("glow", point, Vector2(58, 42) * size, direction.angle(), Color(Color("fa4a09"), alpha * 0.46), "add")
		_stamp("glow", point - direction * 3.0 * _unit, Vector2(28, 19) * size, direction.angle(), Color(Color("ffd35a"), alpha * 0.35), "add")
		if i % 2 == 0:
			_streak(point, point - direction * (14.0 + u * 22.0) * _unit, Color("ffe6a0"), alpha * 0.8, 2.1 * _unit)
	_light(end, 110.0 * _unit, Color("ff6512"), opacity * 0.3)

func _pyro_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.75)
	if fade <= 0: return
	_light(point, (110.0 + age * 100.0) * _unit, Color("ff6810"), fade * 0.5)
	if age < 0.3:
		_stamp("flare", point, Vector2.ONE * (70.0 + age * 100.0) * _unit, age * 2.0, Color(Color("fff1ad"), _fade(age, 0.3) * 0.8), "add")
	_broken_ring(point, (18.0 + age * 130.0) * _unit, 0.7, Color("ff792e"), fade * 0.7, 3.0 * _unit)
	for i in range(20):
		var direction := Vector2.from_angle(i * TAU / 20.0 + _hash(i) * 0.2)
		var at: Vector2 = point + direction * age * (70.0 + _hash(i + 13) * 110.0) * _unit + Vector2(0, -age * age * 35.0) * _unit
		_streak(at, at - direction * (12.0 + age * 22.0) * _unit, Color("ffc45f"), fade * 0.85, 2.0 * _unit)
		if i % 2 == 0:
			_stamp("smoke", at, Vector2.ONE * (26.0 + age * 32.0) * _unit, age + i, Color(Color("59301d"), fade * 0.3))

func _voidflame(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length() < _unit:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	# Slowly rolling dark vapor gives the hot filaments depth, without an opaque
	# rectangular beam. Each stamp and filament has fixed spatial ordering.
	for i in range(11):
		var u: float = float(i) / 10
		var wobble: float = sin(u * 13 - _time * 8) * 6 * _unit * u
		var point: Vector2 = start.lerp(end, u) + normal * wobble
		_stamp("smoke", point, Vector2(42, 31) * _unit * (0.35 + u), _time * 0.5 + i, Color(Color("311e48"), opacity * 0.65), "mix")
		_light(point, (12 + u * 20) * _unit, Color("7f31ce"), opacity * 0.16)
	# Advected flame lobes interrupt the continuous spine, so the breath reads
	# as burning vapor rather than a thin lightning/laser connection.
	for i in range(10):
		var u: float = fposmod(_time * 1.45 + i * 0.103, 1)
		var point: Vector2 = start.lerp(end, u) + normal * sin(i * 3.2 + _time * 5) * u * 7 * _unit
		_stamp("glow", point, Vector2(32, 24) * _unit * (0.4 + u), direction.angle() - 0.35, Color(Color("9b35eb"), opacity * sin(u * PI) * 0.7), "add")
	for strand in range(3):
		var previous_a := Vector2.ZERO
		var previous_b := Vector2.ZERO
		var color: Color = [Color("7025b2"), Color("b259ef"), Color("f0bfff")][strand]
		for i in range(37):
			var u: float = float(i) / 36
			var curl: float = (sin(u * 24 - _time * 29 + strand * 1.7) + sin(u * 41 + _time * 17) * 0.35)
			var middle: Vector2 = start.lerp(end, u) + normal * curl * (1.5 + u * 5) * _unit
			var width: float = [14.0, 8.0, 2.8][strand] * _unit * (0.3 + u * 0.7)
			var a: Vector2 = middle + normal * width
			var b: Vector2 = middle - normal * width
			if i > 0:
				var flicker: float = 0.4 + 0.6 * pow(sin(u * 12 - _time * 9 + strand), 2)
				var edge: Color = Color(color, opacity * (0.55 if strand < 2 else 0.65 * flicker))
				_triangle(previous_a, previous_b, a, edge, edge, edge, "add" if strand > 1 else "mix")
				_triangle(previous_b, b, a, edge, edge, edge, "add" if strand > 1 else "mix")
			previous_a = a
			previous_b = b
	_light(end, 36 * _unit, _tint, opacity * 0.35)
	for i in range(18):
		var u: float = fposmod(_time * 1.8 + float(i) * 0.173, 1)
		var curl: float = sin(i * 7.7 + _time * 9) * u * 17 * _unit
		var point: Vector2 = start.lerp(end, u) + normal * curl
		_streak(point - direction * 5 * _unit, point, Color("e4b0ff"), opacity * sin(u * PI) * 0.8, _unit)

func _ground_wave(start: Vector2, target: Vector2, release: float, contact: float) -> void:
	var direction: Vector2 = (target - start).normalized()
	var normal: Vector2 = direction.orthogonal()
	var previous: Vector2 = start
	for i in range(1, 17):
		var u: float = float(i) / 16
		var arrival: float = lerpf(release, contact, u)
		var age: float = _time - arrival
		var point: Vector2 = start.lerp(target, u) + normal * sin(i * 4.3) * 3 * _unit
		if age >= 0 and age < 0.65:
			var fade: float = 1 - age / 0.65
			_line(PackedVector2Array([previous, point]), Color(Color("2b202a"), fade * 0.9), 5 * _unit)
			_line(PackedVector2Array([previous, point]), Color(_tint, fade * 0.75), 1.3 * _unit, "add")
			if i % 2 == 0:
				var branch: Vector2 = point + normal * (9 if i % 4 == 0 else -9) * _unit - direction * 5 * _unit
				_line(PackedVector2Array([point, branch]), Color(Color("62483c"), fade * 0.6), 1.5 * _unit)
				_rock(point, age, i, 0.6, false)
				_dust(point, age, 0.32, i, 0.45)
		previous = point # Even expired segments never reconnect to the origin.
	var launch_age: float = _time - release
	if launch_age < 0.45:
		_broken_ring(start, (10 + launch_age * 80) * _unit, 0.25, _tint, 1 - launch_age / 0.45, 1.4 * _unit)
		for i in range(3):
			_dust(start, launch_age, 0.45, i + 20, 0.7)

# Extra rock slabs and dust only for Terra's own ground-wave presentation.
# They share the existing absolute-time clock and do not affect combat damage.
# Faultline Slam: stone teeth emerge when the ground wave reaches each point.
func _terra_slam_teeth(start: Vector2, target: Vector2, release: float, contact: float) -> void:
	for i in range(1, 15):
		var u: float = float(i) / 14.0
		var age: float = _time - lerpf(release, contact, u)
		if age < 0.0 or age > .75:
			continue
		var fade: float = _fade(age, .75)
		var point: Vector2 = start.lerp(target, u)
		var height: float = (20.0 + minf(age, .15) * 150.0) * _unit * fade
		var width: float = 15.0 * _unit
		var outline := PackedVector2Array([point + Vector2(-width, 0), point + Vector2(-width * .6, -height * .55), point + Vector2(0, -height), point + Vector2(width * .55, -height * .5), point + Vector2(width, 0)])
		_line(outline, Color(Color("bda47a"), fade * .85), 3.0 * _unit, "add")
		_diamond(point + Vector2(0, -height), Vector2(4.0, 10.0) * _unit * fade, 0.0, Color(Color("9de085"), fade * .8), true)
		for chip in range(3):
			var at: Vector2 = point + Vector2((float(chip) - 1.0) * width * .6, -height - age * (18.0 + float(chip) * 10.0) * _unit)
			_diamond(at, Vector2(2.5, 5.0) * _unit * fade, float(chip), Color(Color("d6c69d"), fade * .6), true)

func _terra_faultline(start: Vector2, target: Vector2, release: float, contact: float) -> void:
	var direction: Vector2 = (target - start).normalized()
	if direction.length_squared() < .001:
		direction = Vector2.RIGHT
	var normal: Vector2 = direction.orthogonal()
	for i in range(1, 13):
		var u: float = float(i) / 12.0
		var age: float = _time - lerpf(release, contact, u)
		if age < 0.0 or age >= .65:
			continue
		var point: Vector2 = start.lerp(target, u) + normal * sin(i * 3.0) * 5.0 * _unit
		_rock(point, age, i + 110, 1.15, true)
		_dust(point, age, .65, i + 130, 1.2)
		if i % 3 == 0:
			_broken_ring(point, (8.0 + age * 38.0) * _unit, .3, Color("b69768"), _fade(age, .65) * .35, 1.5 * _unit)

func _terra_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	_broken_ring(point, (15.0 + age * 145.0) * _unit, .25, Color("c7ab76"), fade * .6, 2.5 * _unit)
	for i in range(10):
		_rock(point, age, i + 180, 1.4, true)
	for i in range(7):
		_dust(point, age, .8, i + 200, 1.4)

func _aerial(feet: Vector2, home: Vector2, direction: Vector2, now: float, takeoff: float, contact: float) -> void:
	var launch_age: float = now - takeoff
	if launch_age >= 0 and launch_age < 0.4:
		_broken_ring(home, (8 + launch_age * 110) * _unit, 0.24, _tint, 1 - launch_age / 0.4, 1.8 * _unit)
		for i in range(3):
			_dust(home, launch_age, 0.4, 8 + i, 0.8)
	if now < takeoff or now >= contact:
		return
	var descent: float = smoothstep(takeoff, contact, now)
	var lean: Vector2 = (-direction * (12 + descent * 30) + Vector2(0, 40)).normalized()
	for i in range(5):
		var side: float = float(i) - 2
		var points := PackedVector2Array()
		for j in range(9):
			var u: float = float(j) / 8
			points.append(feet + Vector2(side * 8, 6) * _unit + lean * u * 42 * _unit + Vector2(sin(u * PI) * side * 4, 0) * _unit)
		_line(points, Color(_tint, 0.2 + 0.14 * (1 - absf(side) / 3)), (1 if i != 2 else 2) * _unit, "add")
	for i in range(8):
		var u: float = fposmod(now * 1.7 + i * 0.137, 1)
		var point: Vector2 = feet + Vector2(sin(i * 6.2 + now * 4) * 18, 8 + u * 40) * _unit
		_diamond(point, Vector2(1.2, 3.5) * _unit * (1 - u), now + i, Color(_tint, (1 - u) * 0.6), false)

func _crystal_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.44)
	if fade <= 0: return
	_light(point, (36 + age * 40) * _unit, _tint, fade * 0.35)
	if age < 0.2:
		var angle: float = direction.angle() - 0.75
		_stamp("spark", point, Vector2(80, 13) * _unit * (0.7 + age * 4), angle, Color(Color("f5e8ff"), _fade(age, 0.2) * 0.9), "add")
		_stamp("spark", point, Vector2(44, 8) * _unit, angle + 1.5, Color(Color("97eaff"), _fade(age, 0.2) * 0.8), "add")
	for i in range(10):
		var angle: float = i * TAU / 10 + _hash(i) * 0.4
		var velocity: Vector2 = Vector2.from_angle(angle) * (42 + _hash(i + 10) * 65) * _unit
		var at: Vector2 = point + velocity * age + Vector2(0, 65 * age * age) * _unit
		var color: Color = _tint.lerp(Color("8deaff"), _hash(i + 9))
		_diamond(at, Vector2(2.5, 7) * _unit * fade, angle + age * (i % 3 - 1) * 4, Color(color, fade), true)
		if i % 3 == 0:
			_stamp("flare", at, Vector2.ONE * 10 * _unit * fade, 0, Color(color, fade * 0.65), "add")

func _fire_impact(point: Vector2, direction: Vector2, age: float, sustain: float) -> void:
	var fade: float = _fade(maxf(0, age - sustain), 0.3)
	if fade <= 0: return
	_light(point, 46 * _unit, _tint, fade * 0.32)
	for i in range(6):
		var phase: float = fposmod(age * 1.5 + i * 0.167, 1)
		var at: Vector2 = point + direction * phase * 16 * _unit + Vector2(sin(i * 4.1 + age * 3) * 13, -phase * 27) * _unit
		_stamp("smoke", at, Vector2(35, 30) * _unit * (0.6 + phase), i + age, Color(Color("3b2454"), fade * (1 - phase) * 0.7))
		_stamp("glow", at, Vector2(18, 25) * _unit * (1 - phase), age, Color(Color("b95cff"), fade * (1 - phase) * 0.45), "add")
	for i in range(9):
		var phase: float = fposmod(age * 1.7 + i * 0.113, 1)
		var at: Vector2 = point + Vector2(((_hash(i) - 0.5) * 38) * phase, -phase * (20 + _hash(i + 8) * 28)) * _unit
		_streak(at, at + Vector2(1, -4) * _unit, Color("e5afff"), fade * sin(phase * PI), _unit)

func _landing(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.6)
	if fade <= 0: return
	_broken_ring(point, (12 + age * 125) * _unit, 0.26, _tint, fade * 0.8, 2.0 * _unit)
	_broken_ring(point, (8 + age * 90) * _unit, 0.3, Color("e3faff"), fade * 0.6, _unit)
	for i in range(6): _dust(point, age, 0.58, i, 0.8)
	if age < 0.18:
		_stamp("spark", point + Vector2(0, -8) * _unit, Vector2(52, 10) * _unit, PI / 2, Color(_tint, _fade(age, 0.18) * 0.8), "add")
	for i in range(6):
		var at: Vector2 = point + Vector2((_hash(i) - 0.5) * age * 160, -age * (45 + _hash(i + 1) * 70) + age * age * 140) * _unit
		_diamond(at, Vector2(2, 5) * _unit * fade, age * 3 + i, Color(_tint, fade * 0.7), true)

# Warden Skyfall: pale wind, spectral blade and landing shards.
func _warden_skyfall_charge(blade: Vector2, home: Vector2, frame: float, takeoff: float) -> void:
	if frame >= takeoff:
		return
	var amount: float = smoothstep(3.0, takeoff, frame)
	_light(blade, (30.0 + amount * 48.0) * _unit, Color("c4e9ef"), amount * 0.25)
	for ring in range(3):
		_broken_ring(home, (28.0 + float(ring) * 19.0) * _unit, 0.24, Color("b7d7d3"), amount * 0.6, 1.8 * _unit)

func _warden_skyfall_ascent(feet: Vector2, frame: float, takeoff: float, impact: float) -> void:
	var progress: float = clampf((frame - takeoff) / maxf(1.0, impact - takeoff), 0.0, 1.0)
	var fade: float = sin(PI * progress)
	for i in range(9):
		var point: Vector2 = feet + Vector2((float(i) - 4.0) * 5.0, 8.0 + float(i % 3) * 5.0) * _unit
		_streak(point, point + Vector2(0, 24.0 + float(i % 4) * 8.0) * _unit, Color("bde6e9"), fade * 0.55, 1.5 * _unit)
	_light(feet, 60.0 * _unit, Color("c1e4dd"), fade * 0.2)

func _warden_skyfall_blade(spec: Dictionary, frame: float, blade: Vector2, direction: Vector2) -> void:
	var start: float = float(spec["trail_start"])
	var end: float = float(spec["trail_end"])
	if frame <= start or frame >= end:
		return
	var fade: float = sin(PI * (frame - start) / (end - start))
	for i in range(7):
		var offset: Vector2 = direction.orthogonal() * (float(i) - 3.0) * 5.0 * _unit
		_streak(blade + offset - direction * 35.0 * _unit, blade + offset, Color("e2f7ee"), fade * 0.68, 1.8 * _unit)
	_light(blade, 65.0 * _unit, Color("c0e7df"), fade * 0.25)

func _warden_skyfall_impact(point: Vector2, age: float) -> void:
	_landing(point, age)
	var fade: float = _fade(age, 0.66)
	if fade <= 0.0:
		return
	_light(point, (80.0 + age * 70.0) * _unit, Color("c2e9de"), fade * 0.32)
	for ring in range(3):
		_broken_ring(point, (15.0 + age * (150.0 - float(ring) * 22.0)) * _unit, 0.3, Color("d9f0dc"), fade * 0.65, 2.0 * _unit)
	for i in range(14):
		var angle: float = TAU * float(i) / 14.0
		var ray := Vector2.from_angle(angle)
		var at: Vector2 = point + Vector2(ray.x, ray.y * 0.4) * (14.0 + age * (95.0 + float(i % 4) * 8.0)) * _unit + Vector2(0, -age * 24.0) * _unit
		_diamond(at, Vector2(2.4, 8.0) * _unit * fade, angle, Color(Color("e0f7e9"), fade * 0.75), true)

# Warden howl: shadow pressure rings, not flame; all sampled on attack clock.
func _warden_howl_charge(mouth: Vector2, amount: float) -> void:
	_light(mouth, (28.0 + 50.0 * amount) * _unit, Color("a989cc"), amount * 0.3)
	for ring in range(3):
		var radius: float = (12.0 + float(ring) * 8.0 + amount * 8.0) * _unit
		_arc(mouth, radius, _time + float(ring), _time + float(ring) + 4.4, Color("ccafe8"), amount * 0.55, 1.8 * _unit, 0.75)

func _warden_howl_wave(start: Vector2, target: Vector2, reach: float, opacity: float) -> void:
	var delta: Vector2 = target - start
	if delta.length() < _unit or reach <= 0.0:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	for i in range(9):
		var u: float = reach * (float(i + 1) / 10.0)
		var at: Vector2 = start.lerp(target, u)
		var radius: float = (9.0 + 26.0 * u) * _unit
		_arc(at, radius, direction.angle() - 1.2, direction.angle() + 1.2, Color("c1a1df"), opacity * (0.35 + 0.35 * u), 2.0 * _unit, 0.85)
		var wobble: float = sin(_time * 8.0 + float(i) * 2.0) * 8.0 * u * _unit
		_stamp("smoke", at + normal * wobble, Vector2(28.0, 23.0) * _unit * (0.5 + u), _time + float(i), Color(Color("30233e"), opacity * 0.35), "mix")
	for i in range(12):
		var u: float = reach * fposmod(_time * 1.3 + float(i) / 12.0, 1.0)
		var at: Vector2 = start.lerp(target, u) + normal * sin(float(i) * 4.0 + _time * 5.0) * u * 12.0 * _unit
		_streak(at - direction * 7.0 * _unit, at, Color("dfc5f2"), opacity * sin(PI * u) * 0.65, 1.5 * _unit)

func _warden_howl_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.58)
	if fade <= 0.0:
		return
	_light(point, (70.0 + age * 70.0) * _unit, Color("ac88d0"), fade * 0.3)
	for ring in range(3):
		_broken_ring(point, (16.0 + age * (140.0 - 20.0 * float(ring))) * _unit, 0.8, Color("c6a8e1"), fade * 0.65, 2.0 * _unit)
	for i in range(12):
		var angle: float = direction.angle() + float(i) * TAU / 12.0
		var ray := Vector2.from_angle(angle)
		var at: Vector2 = point + ray * (12.0 + age * (80.0 + float(i % 4) * 8.0)) * _unit
		_diamond(at, Vector2(2.5, 7.0) * _unit * fade, angle, Color(Color("d9bdf2"), fade * 0.75), true)
		if i < 4:
			_stamp("smoke", at, Vector2(26.0, 22.0) * _unit, angle + age, Color(Color("34243f"), fade * 0.35), "mix")

# Wolfskin Warden only: heavy mineral blade and grounded impact layers.
func _warden_fault_charge(blade: Vector2, feet: Vector2, amount: float) -> void:
	_light(blade, (35.0 + 55.0 * amount) * _unit, Color("cda275"), amount * 0.28)
	for i in range(7):
		var angle: float = TAU * float(i) / 7.0 - _time
		var at: Vector2 = blade + Vector2.from_angle(angle) * (34.0 - 16.0 * amount) * _unit
		_diamond(at, Vector2(2.5, 6.5) * _unit * amount, angle, Color(Color("d7bd95"), amount * 0.68), true)
	_broken_ring(feet, 45.0 * _unit, 0.25, Color("a88d6a"), amount * 0.45, 1.8 * _unit)

func _warden_fault_trail(spec: Dictionary, frame: float, blade: Vector2, direction: Vector2) -> void:
	var start: float = float(spec["trail_start"])
	var end: float = float(spec["trail_end"])
	if frame <= start or frame >= end:
		return
	var fade: float = sin(PI * (frame - start) / (end - start))
	var normal: Vector2 = direction.orthogonal()
	for i in range(7):
		var at: Vector2 = blade + normal * (float(i) - 3.0) * 5.0 * _unit
		_streak(at - direction * (28.0 + float(i % 3) * 7.0) * _unit, at, Color("e5cba1"), fade * 0.7, 2.0 * _unit)
	_light(blade, 62.0 * _unit, Color("d6af7b"), fade * 0.22)

func _warden_fault_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.68)
	if fade <= 0.0:
		return
	_light(point, (75.0 + age * 95.0) * _unit, Color("d6aa74"), fade * 0.3)
	for ring in range(3):
		_broken_ring(point, (14.0 + age * (140.0 - 22.0 * float(ring))) * _unit, 0.35, Color("d4b68c"), fade * 0.68, 2.0 * _unit)
	for i in range(10):
		_rock(point, age, i + 430, 1.1, true)
		if i < 6:
			_dust(point, age, 0.68, i + 450, 1.05)
		var angle: float = direction.angle() + (float(i) - 4.5) * 0.35
		var ray := Vector2.from_angle(angle)
		var at: Vector2 = point + ray * (12.0 + age * (75.0 + float(i) * 7.0)) * _unit
		_streak(at - ray * 8.0 * _unit, at, Color("e7c99e"), fade * 0.65, 1.5 * _unit)

# Sovereign Faultbreaker: amber mineral slabs on the director's sampled clock.
func _sovereign_fault_charge(blade: Vector2, home: Vector2, amount: float) -> void:
	_light(blade, (32.0 + amount * 64.0) * _unit, Color("edb46b"), amount * 0.32)
	for ring in range(2):
		_broken_ring(home, (32.0 + float(ring) * 20.0) * _unit, 0.25, Color("b98a54"), amount * 0.55, 2.0 * _unit)
	for i in range(8):
		var angle: float = float(i) * TAU / 8.0 + _time * 0.8
		var at: Vector2 = blade + Vector2.from_angle(angle) * (35.0 - amount * 15.0) * _unit
		_diamond(at, Vector2(3.0, 7.0) * _unit * amount, angle, Color(Color("f2c88a"), amount * 0.75), true)

func _sovereign_fault_wave(home: Vector2, target: Vector2, release: float, contact: float) -> void:
	var direction: Vector2 = (target - home).normalized()
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT
	var normal: Vector2 = direction.orthogonal()
	for i in range(1, 13):
		var u: float = float(i) / 12.0
		var age: float = _time - lerpf(release, contact, u)
		if age < 0.0 or age >= 0.65:
			continue
		var fade: float = _fade(age, 0.65)
		var at: Vector2 = home.lerp(target, u) + normal * sin(float(i) * 3.0) * 4.0 * _unit
		_rock(at, age, i + 310, 1.05, true)
		if i % 2 == 0:
			_dust(at, age, 0.65, i + 330, 1.0)
		var height: float = sin(PI * clampf(age / 0.65, 0.0, 1.0)) * (18.0 + 6.0 * float(i % 3)) * _unit
		if height > 0.5:
			var shard := PackedVector2Array([at + Vector2(-7.0, 0) * _unit, at + Vector2(0, -height), at + Vector2(7.0, 0) * _unit])
			_poly(shard, Color(Color("9e744f"), fade * 0.8))
			_line(PackedVector2Array([shard[0], shard[1], shard[2]]), Color(Color("f1c789"), fade * 0.6), 1.3 * _unit, "add")
	var launch_age: float = _time - release
	if launch_age >= 0.0 and launch_age < 0.38:
		_light(home, (65.0 + launch_age * 70.0) * _unit, Color("edbb74"), _fade(launch_age, 0.38) * 0.35)
		for i in range(4):
			_dust(home, launch_age, 0.38, i + 350, 1.0)

func _sovereign_fault_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.8)
	if fade <= 0.0:
		return
	_light(point, (85.0 + age * 80.0) * _unit, Color("e4ae67"), fade * 0.35)
	for ring in range(3):
		_broken_ring(point, (15.0 + age * (155.0 - float(ring) * 25.0)) * _unit, 0.28, Color("e8be81"), fade * 0.7, 2.0 * _unit)
	for i in range(12):
		_rock(point, age, i + 370, 1.25, true)
		var angle: float = TAU * float(i) / 12.0
		var ray := Vector2.from_angle(angle)
		var at: Vector2 = point + Vector2(ray.x, ray.y * 0.35) * (12.0 + age * 100.0) * _unit + Vector2(0, -age * 38.0) * _unit
		_diamond(at, Vector2(3.0, 8.0) * _unit * fade, angle, Color(Color("f0c58c"), fade * 0.75), true)

# Sovereign Aetherfall: sampled-clock takeoff, aerial blade and landing effects.
func _sovereign_aether_charge(blade: Vector2, home: Vector2, amount: float, frame: float, takeoff: float) -> void:
	if frame >= takeoff:
		return
	_light(blade, (28.0 + amount * 55.0) * _unit, Color("caeaff"), amount * 0.32)
	for ring in range(3):
		_broken_ring(home, (28.0 + ring * 18.0) * _unit, 0.26, Color("e5d7aa"), amount * 0.65, 2.0 * _unit)
	for i in range(8):
		var angle: float = float(i) * TAU / 8.0 + _time
		var at: Vector2 = home + Vector2(cos(angle) * 55.0, sin(angle) * 15.0) * _unit
		_diamond(at, Vector2(2.0, 6.0) * _unit * amount, angle, Color(Color("e5f4ff"), amount * 0.75), true)

func _sovereign_aether_ascent(feet: Vector2, direction: Vector2, frame: float, start: float, impact: float) -> void:
	var progress: float = clampf((frame - start) / maxf(1.0, impact - start), 0.0, 1.0)
	var fade: float = sin(PI * progress)
	for i in range(9):
		var side: float = (float(i) - 4.0) * 5.0 * _unit
		var point: Vector2 = feet + Vector2(side, (10.0 + float(i % 3) * 6.0) * _unit)
		_streak(point, point + Vector2(0, (24.0 + float(i % 4) * 9.0) * _unit), Color("b8e5ff"), fade * 0.55, 1.5 * _unit)
	_light(feet, 62.0 * _unit, Color("b7ddff"), fade * 0.2)

func _sovereign_aether_blade(spec: Dictionary, frame: float, blade: Vector2, direction: Vector2) -> void:
	var start: float = float(spec["trail_start"])
	var end: float = float(spec["trail_end"])
	if frame <= start or frame >= end:
		return
	var strength: float = sin(PI * (frame - start) / (end - start))
	for i in range(7):
		var offset: Vector2 = direction.orthogonal() * (float(i) - 3.0) * 5.0 * _unit
		_streak(blade + offset - direction * 34.0 * _unit, blade + offset, Color("f4eacb"), strength * 0.65, 1.8 * _unit)
	_light(blade, 75.0 * _unit, Color("d4eeff"), strength * 0.3)

func _sovereign_aether_impact(point: Vector2, age: float) -> void:
	_landing(point, age)
	var fade: float = _fade(age, 0.7)
	if fade <= 0.0:
		return
	_light(point, (90.0 + age * 70.0) * _unit, Color("d5eaff"), fade * 0.35)
	for ring in range(3):
		_broken_ring(point, (18.0 + age * (180.0 - ring * 28.0)) * _unit, 0.32, Color("f2dfaa"), fade * 0.7, 2.0 * _unit)
	for i in range(16):
		var angle: float = TAU * float(i) / 16.0
		var ray := Vector2.from_angle(angle)
		var at: Vector2 = point + Vector2(ray.x, ray.y * 0.45) * (14.0 + age * (110.0 + 8.0 * float(i % 4))) * _unit + Vector2(0, -age * 25.0) * _unit
		_diamond(at, Vector2(3.0, 9.0) * _unit * fade, angle, Color(Color("e5f4ff"), fade * 0.85), true)

# Original Sovereign breath accents: sampled-clock shadow crystals and flame.
func _sovereign_void_charge(mouth: Vector2, feet: Vector2, amount: float) -> void:
	_light(mouth, (30.0 + amount * 70.0) * _unit, Color("a65ce0"), amount * 0.32)
	for i in range(10):
		var angle: float = float(i) * TAU / 10.0 - _time * 2.2
		var at: Vector2 = mouth + Vector2.from_angle(angle) * (45.0 - amount * 26.0) * _unit
		_diamond(at, Vector2(2.8, 7.5) * _unit * amount, angle, Color(Color("c896f4"), amount * 0.72), true)
	for ring in range(2):
		_broken_ring(feet, (36.0 + ring * 18.0) * _unit, 0.27, Color("a965e8"), amount * 0.5, 1.6 * _unit)

func _sovereign_void_stream(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length() < _unit:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	for i in range(14):
		var u: float = fposmod(_time * 1.2 + float(i) / 14.0, 1.0)
		var at: Vector2 = start.lerp(end, u) + normal * sin(_time * 7.0 + i * 2.3) * (4.0 + u * 18.0) * _unit
		var strength: float = opacity * sin(PI * u)
		_stamp("smoke", at, Vector2(35.0, 24.0) * _unit * (0.6 + u), _time + i, Color(Color("281436"), strength * 0.6))
		_diamond(at, Vector2(2.5, 8.0) * _unit * (0.7 + u), direction.angle() + 0.4, Color(Color("d9a8ff"), strength * 0.7), true)

func _sovereign_void_impact(point: Vector2, direction: Vector2, age: float, sustain: float) -> void:
	_fire_impact(point, direction, age, sustain)
	var fade: float = _fade(maxf(0.0, age - sustain), 0.42)
	if fade <= 0.0:
		return
	_light(point, 86.0 * _unit, Color("b876ea"), fade * 0.34)
	for ring in range(2):
		var radius: float = (18.0 + minf(age, 0.42) * (140.0 - ring * 30.0)) * _unit
		_broken_ring(point, radius, 0.75, Color("cb9afa"), fade * 0.6, 2.0 * _unit)
	for i in range(12):
		var phase: float = fposmod(age * 1.3 + float(i) / 12.0, 1.0)
		var angle: float = float(i) * TAU / 12.0 + direction.angle()
		var ray := Vector2.from_angle(angle)
		var at: Vector2 = point + ray * (14.0 + phase * 65.0) * _unit + Vector2(0, -phase * 10.0) * _unit
		_diamond(at, Vector2(3.0, 9.0) * _unit * (1.0 - phase * 0.5), angle, Color(Color("dcadff"), fade * sin(phase * PI) * 0.8), true)

# Original Sovereign-only crystal blade layers; every packet uses sampled time.
func _sovereign_cleave_charge(point: Vector2, feet: Vector2, amount: float) -> void:
	_light(point, (42.0 + 58.0 * amount) * _unit, Color("d8a7ff"), amount * 0.30)
	for i in range(8):
		var angle: float = float(i) * TAU / 8.0 + _time * 1.4
		var radius: float = (36.0 - 18.0 * amount) * _unit
		var at: Vector2 = point + Vector2.from_angle(angle) * radius
		_diamond(at, Vector2(2.5, 8.0) * _unit * amount, angle, Color(Color("e7ceff"), amount * 0.75), true)
	for ring in range(2):
		_arc(feet, (28.0 + ring * 17.0) * _unit, _time + ring, _time + ring + 4.7, Color("b77dff"), amount * 0.55, 2.0 * _unit, 0.3)

func _sovereign_cleave_trail(spec: Dictionary, frame: float, tip: Vector2, direction: Vector2) -> void:
	var start: float = float(spec["trail_start"])
	var end: float = float(spec["trail_end"])
	if frame < start or frame > end:
		return
	var strength: float = sin(PI * clampf((frame - start) / (end - start), 0.0, 1.0))
	var normal: Vector2 = direction.orthogonal()
	for i in range(9):
		var offset: Vector2 = normal * (float(i) - 4.0) * 4.0 * _unit
		var length: float = (24.0 + float(i % 3) * 9.0) * _unit
		_streak(tip + offset - direction * length, tip + offset, Color("e6cbff"), strength * 0.7, 1.8 * _unit)
	_light(tip, 65.0 * _unit, Color("c38bff"), strength * 0.3)

func _sovereign_cleave_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.60)
	if fade <= 0.0:
		return
	_light(point, (80.0 + age * 100.0) * _unit, Color("ce9bff"), fade * 0.4)
	for ring in range(3):
		for seg in range(6):
			var angle: float = float(seg) * TAU / 6.0 + float(ring) * 0.3
			_arc(point, (16.0 + age * (160.0 - 20.0 * ring)) * _unit, angle, angle + 0.65, Color("ead6ff"), fade * 0.65, 2.0 * _unit, 0.8)
	for i in range(16):
		var angle: float = direction.angle() + float(i) * TAU / 16.0
		var ray := Vector2.from_angle(angle)
		var at: Vector2 = point + ray * (12.0 + age * (95.0 + 9.0 * float(i % 4))) * _unit
		_diamond(at, Vector2(3.0, 9.0) * _unit * fade, angle, Color(Color("e9d5ff"), fade * 0.85), true)

# Original Cheester-only reactor layers, sampled on the director's attack clock.
func _cheester_knuckle_charge(point: Vector2, amount: float) -> void:
	_light(point, (55.0 + amount * 70.0) * _unit, Color("35e2f6"), amount * 0.32)
	for i in range(3):
		var angle: float = _time * (2.4 if i % 2 == 0 else -1.8) + float(i) * TAU / 3.0
		_arc(point, (18.0 + i * 8.0 + amount * 7.0) * _unit, angle, angle + 1.5, Color("8bf7ff"), amount * 0.65, 2.0 * _unit, 0.8)
	for i in range(8):
		var phase: float = fposmod(_time * 1.5 + float(i) / 8.0, 1.0)
		var direction := Vector2.from_angle(float(i) * TAU / 8.0 - _time * 1.4)
		var start: Vector2 = point + direction * (18.0 + (1.0 - phase) * 30.0) * _unit
		_streak(start, start - direction * 7.0 * _unit, Color("b3fbff"), sin(phase * PI) * amount * 0.7, 1.5 * _unit)

func _cheester_knuckle_trail(spec: Dictionary, frame: float, fist: Vector2, direction: Vector2) -> void:
	var start: float = float(spec["trail_start"])
	var end: float = float(spec["trail_end"])
	if frame < start or frame > end:
		return
	var fade: float = sin(clampf((frame - start) / maxf(1.0, end - start), 0.0, 1.0) * PI)
	var normal: Vector2 = direction.orthogonal()
	for i in range(5):
		var offset: Vector2 = normal * (float(i) - 2.0) * 6.0 * _unit
		_streak(fist + offset - direction * (38.0 + i * 5.0) * _unit, fist + offset, Color("5deeff"), fade * 0.5, (2.0 if i == 2 else 1.0) * _unit)
	_light(fist, 65.0 * _unit, Color("7ceeff"), fade * 0.24)

func _cheester_knuckle_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.48)
	if fade <= 0.0:
		return
	_light(point, (75.0 + age * 100.0) * _unit, Color("56dfff"), fade * 0.32)
	for ring in range(3):
		var radius: float = (18.0 + age * (150.0 - ring * 25.0)) * _unit
		_arc(point, radius, direction.angle() - 1.3, direction.angle() + 1.3, Color("b9faff"), fade * (0.65 - ring * 0.15), 2.0 * _unit, 0.7)
	for i in range(12):
		var angle: float = direction.angle() + (float(i) - 5.5) * 0.26
		var ray := Vector2.from_angle(angle)
		var at: Vector2 = point + ray * (18.0 + age * (100.0 + i * 6.0)) * _unit
		_streak(at - ray * 12.0 * _unit, at, Color("c1fcff"), fade * 0.75, 1.5 * _unit)

func _reactor_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.42)
	if fade <= 0: return
	_light(point, (34 + age * 30) * _unit, _tint, fade * 0.4)
	for i in range(2):
		var center: Vector2 = point + direction * age * 20 * _unit
		_arc(center, (9 + age * (110 - i * 30)) * _unit, direction.angle() - 1.35, direction.angle() + 1.35, _tint, fade * (0.7 - i * 0.2), (2 - i * 0.6) * _unit, 0.75)
	if age < 0.16:
		_stamp("flare", point, Vector2(48, 48) * _unit, direction.angle(), Color(Color("e8fdff"), _fade(age, 0.16) * 0.9), "add")
	for i in range(12):
		var angle: float = direction.angle() + (_hash(i) - 0.5) * 3.7
		var velocity: Vector2 = Vector2.from_angle(angle) * (65 + _hash(i + 10) * 100) * _unit
		var at: Vector2 = point + velocity * age + Vector2(0, age * age * 80) * _unit
		_streak(at - velocity.normalized() * (3 + fade * 6) * _unit, at, _tint.lerp(Color("e6fcff"), _hash(i + 2)), fade * 0.9, (0.8 + _hash(i)) * _unit)

# Cheester's Rindquake: ochre fault rings and debris use the shared attack time.
func _cheester_rindquake_wave(home: Vector2, target: Vector2, release: float, contact: float) -> void:
	var progress: float = clampf((_time - release) / maxf(0.01, contact - release), 0.0, 1.0)
	var head: Vector2 = home.lerp(target, progress)
	var alpha: float = sin(progress * PI)
	_light(head, 75.0 * _unit, Color("ffbd53"), alpha * 0.28)
	for i in range(3):
		var back: float = clampf(progress - i * 0.1, 0.0, 1.0)
		var point: Vector2 = home.lerp(target, back)
		_broken_ring(point, (20.0 + i * 9.0) * _unit, 0.28, Color("d9903f"), alpha * 0.62, 2.0 * _unit)
	for i in range(5):
		_rock(head, progress * 0.2, i + 120, 0.7, true)

func _cheester_rindquake_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.65)
	if fade <= 0.0:
		return
	_light(point, (75.0 + age * 80.0) * _unit, Color("ffc766"), fade * 0.3)
	for i in range(3):
		_broken_ring(point, (20.0 + age * (130.0 - i * 20.0)) * _unit, 0.32, Color("f4b65d"), fade * (0.75 - i * 0.18), 2.0 * _unit)
	for i in range(8):
		_rock(point, age, i + 140, 1.15, true)
	for i in range(4):
		_dust(point, age, 0.65, i + 160, 1.1)

func _earth_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, 0.65)
	if fade <= 0: return
	_broken_ring(point, (12 + age * 120) * _unit, 0.24, _tint, fade * 0.75, 1.6 * _unit)
	_light(point, 42 * _unit, _tint, fade * 0.25)
	if age < 0.2:
		_stamp("glow", point + Vector2(0,-2) * _unit, Vector2(72,18) * _unit, 0, Color(_tint, _fade(age,0.2) * 0.65), "add")
	for i in range(8): _rock(point, age, i + 30, 1, true)
	for i in range(6): _dust(point, age, 0.65, i + 40, 1.15)

func _rock(origin: Vector2, age: float, seed: int, strength: float, eruption: bool) -> void:
	var life: float = 0.58 if eruption else 0.38
	var fade: float = _fade(age, life)
	if fade <= 0: return
	var vx: float = (_hash(seed) - 0.5) * (140 if eruption else 45)
	var vy: float = -(105 + _hash(seed + 11) * 100 if eruption else 65 + _hash(seed + 11) * 65) * strength
	var point: Vector2 = origin + Vector2(vx * age, minf(0, vy * age + 155 * age * age)) * _unit
	var radius: float = (4.5 + _hash(seed + 5) * 4.5) * _unit * strength * sqrt(fade)
	var angle: float = seed * 2.3 + age * (_hash(seed + 2) - 0.5) * 6
	var color: Color = Color("96734a") if _terra else (Color("d99b43") if _cheese else Color("65536f"))
	var points := PackedVector2Array()
	for i in range(5):
		points.append(point + Vector2.from_angle(angle + i * TAU / 5) * radius * (0.8 + _hash(seed + i) * 0.4))
	_poly(points, Color(color, fade * 0.95))
	_triangle(point, points[0], points[1], Color(color.lightened(0.3), fade), Color(color.lightened(0.3), fade), Color(color.lightened(0.3), fade))
	_line(PackedVector2Array([points[2], points[3], points[4]]), Color(color.darkened(0.4), fade), maxf(0.7, _unit))
	if _cheese:
		# Small dark rind/cheese-hole mark, not the dragon's crystal sliver.
		_stamp("glow", point, Vector2.ONE * radius * 0.65, 0, Color(Color("70451e"), fade * 0.8))
	else:
		_line(PackedVector2Array([points[0], points[1]]), Color(Color("e8c58c"), fade * 0.8), maxf(0.7, _unit), "add")

func _dust(origin: Vector2, age: float, life: float, seed: int, strength: float) -> void:
	var fade: float = _fade(age, life)
	if fade <= 0: return
	var side: float = _hash(seed) - 0.5
	var point: Vector2 = origin + Vector2(side * (8 + age * 85), -4 - age * (9 + _hash(seed + 4) * 22)) * _unit
	var size: Vector2 = Vector2(28 + age * 55, 18 + age * 28) * _unit * strength
	var color: Color = Color("a28a65") if _terra else (Color("a88760") if _cheese else Color("8d8295"))
	_stamp("smoke", point, size, seed + age * side, Color(color, sin(clampf(age / life, 0, 1) * PI) * fade * 0.55))

func _electric(start: Vector2, end: Vector2, alpha: float, seed: int) -> void:
	var points := PackedVector2Array()
	var normal: Vector2 = (end - start).normalized().orthogonal()
	for i in range(6):
		var u: float = float(i) / 5
		points.append(start.lerp(end, u) + normal * sin(u * PI) * sin(i * 9 + floor(_time * 18) + seed) * 3 * _unit)
	_line(points, Color(Color("b9f7ff"), alpha), maxf(0.7, _unit), "add")

func _broken_ring(point: Vector2, radius: float, flatten: float, color: Color, alpha: float, width: float) -> void:
	for i in range(4):
		var start: float = float(i) * TAU / 4 + 0.12
		_arc(point, radius, start, start + TAU / 4 - 0.26, color, alpha, width, flatten)

func _arc(point: Vector2, radius: float, start: float, end: float, color: Color, alpha: float, width: float, flatten: float) -> void:
	if alpha <= 0 or radius <= 0: return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in range(17):
		var u: float = float(i) / 16
		var angle: float = lerpf(start, end, u)
		points.append(point + Vector2(cos(angle), sin(angle) * flatten) * radius)
		colors.append(Color(color, clampf(alpha * sin(u * PI), 0, 1)))
	_out.append({"kind":"line", "points":points, "colors":colors, "width":maxf(0.6, width), "blend":"add", "role":_role})

func _diamond(point: Vector2, half_size: Vector2, angle: float, color: Color, faceted: bool) -> void:
	if half_size.x <= 0.2 or half_size.y <= 0.2 or color.a < 0.01: return
	var points := PackedVector2Array()
	for offset in [Vector2(0,-half_size.y),Vector2(half_size.x,0),Vector2(0,half_size.y),Vector2(-half_size.x,0)]:
		points.append(point + (offset as Vector2).rotated(angle))
	_poly(points, color)
	if faceted:
		_triangle(points[0], points[1], points[2], Color(color.lightened(0.4),color.a),Color(color.lightened(0.4),color.a),Color(color.lightened(0.4),color.a))

func _streak(start: Vector2, end: Vector2, color: Color, alpha: float, width: float) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < 0.01: return
	_stamp("spark", (start + end) * 0.5, Vector2(delta.length() * 1.65, maxf(1.8, width * 5)), delta.angle(), Color(color, alpha * 0.8), "add")

func _light(point: Vector2, diameter: float, color: Color, alpha: float) -> void:
	# Tag only actual colored glow sources for optional battle environment lighting.
	if alpha <= 0.001 or diameter < 0.01:
		return
	_out.append({"kind":"sprite", "texture":"glow", "position":point, "size":Vector2.ONE * diameter, "angle":0.0, "color":Color(color, alpha), "blend":"add", "role":_role, "environment_light":true})

func _stamp(texture: String, point: Vector2, size: Vector2, angle: float, color: Color, blend: String = "mix") -> void:
	if color.a <= 0.001 or size.x < 0.01 or size.y < 0.01: return
	_out.append({"kind":"sprite", "texture":texture, "position":point, "size":size, "angle":angle, "color":color, "blend":blend, "role":_role})

func _poly(points: PackedVector2Array, color: Color, blend: String = "mix") -> void:
	var area: float = 0
	for i in range(1, points.size() - 1):
		area += (points[i] - points[0]).cross(points[i + 1] - points[0])
	if absf(area) < 0.08 or color.a < 0.005: return
	_out.append({"kind":"poly", "points":points, "colors":PackedColorArray([color]), "blend":blend, "role":_role})

func _triangle(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color, blend: String = "mix") -> void:
	if absf((b-a).cross(c-a)) <= 0.04 or maxf(ca.a, maxf(cb.a, cc.a)) < 0.005: return
	_out.append({"kind":"poly", "points":PackedVector2Array([a,b,c]), "colors":PackedColorArray([ca,cb,cc]), "blend":blend, "role":_role})

func _line(points: PackedVector2Array, color: Color, width: float, blend: String = "mix") -> void:
	_out.append({"kind":"line", "points":points, "colors":PackedColorArray([color]), "width":maxf(0.6,width), "blend":blend, "role":_role})

func _hash(seed: int) -> float:
	return fposmod(sin(float(seed) * 127.1 + 31.7) * 43758.5453, 1)

func _fade(age: float, duration: float) -> float:
	return clampf(1 - age / duration, 0, 1)

func _grave_charge(point: Vector2, amount: float, gene: String) -> void:
	var color := Color("a15cbb") if gene == "Umbra" else Color("b79572")
	_light(point, (75.0 + amount * 120.0) * _unit, color, amount * .3)
	for i in range(5):
		var rotation: float = _time * (1.4 if i % 2 == 0 else -1.8)
		_arc(point, (20.0 + i * 10.0 + amount * 20.0) * _unit, rotation, rotation + TAU * .7, color, amount * .55, 2.0 * _unit, .62)
	for i in range(12):
		var phase: float = fposmod(_time * .9 + i / 12.0, 1.0)
		var at: Vector2 = point + Vector2.from_angle(i * TAU / 12.0 + _time) * (75.0 - phase * 55.0) * _unit
		_stamp("smoke", at, Vector2.ONE * (18.0 + phase * 10.0) * _unit, i, Color(color.darkened(.35), amount * sin(phase * PI) * .45))

# Gravebound Grasp: clip-scoped release ring and spirit motes.
func _grave_grasp_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (25.0 + age * (115.0 + float(ring) * 25.0)) * _unit
		for segment in range(8):
			var points := PackedVector2Array()
			for i in range(7):
				var angle: float = float(segment) * TAU / 8.0 + float(i) * .09 + age * .3
				points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
			_line(points, Color(Color("a76ac1"), fade * .6), (3.2 - float(ring) * .5) * _unit, "add")

func _grave_grasp_motes(point: Vector2, direction: Vector2, opacity: float) -> void:
	var normal: Vector2 = direction.orthogonal()
	for i in range(14):
		var phase: float = fposmod(_time * 1.1 + float(i) * .19, 1.0)
		var at: Vector2 = point - direction * phase * 90.0 * _unit + normal * sin(float(i) * 2.1 + _time * 4.0) * (10.0 + phase * 30.0) * _unit
		_diamond(at, Vector2(2.5, 9.0) * _unit * (1.0 - phase * .5), direction.angle(), Color(Color("d6a5ed"), opacity * (1.0 - phase) * .8), true)

func _grave_surge(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < .01:
		return
	var normal: Vector2 = delta.normalized().orthogonal()
	for strand in range(7):
		var points := PackedVector2Array()
		for j in range(16):
			var u: float = float(j) / 15.0
			points.append(start.lerp(end, u) + normal * ((strand - 3.0) * (3.0 + 9.0 * u) + sin(u * 15.0 - _time * 7.0 + strand) * (5.0 + u * 12.0)) * _unit)
		_line(points, Color(Color("a552ca"), opacity * (.25 if strand % 2 == 0 else .55)), (5.0 if strand % 2 == 0 else 2.5) * _unit, "add")
	for i in range(10):
		var u: float = float(i) / 10.0
		var at: Vector2 = start.lerp(end, u) + normal * sin(_time * 5.0 + i) * 15.0 * _unit
		_stamp("smoke", at, Vector2.ONE * (40.0 + u * 75.0) * _unit, i + _time, Color(Color("2c1838"), opacity * .6))
	# Three spectral talons fan out at the advancing front.
	var direction: Vector2 = delta.normalized()
	for i in range(3):
		var root: Vector2 = end + normal * (i - 1.0) * 25.0 * _unit
		var claw := PackedVector2Array([root - direction * 35.0 * _unit, root + normal * (i - 1.0) * 12.0 * _unit, root + direction * 38.0 * _unit])
		_line(claw, Color(Color("d793ef"), opacity * .8), 5.0 * _unit, "add")

func _grave_umbra_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, .9)
	if fade <= 0.0:
		return
	_light(point, (140.0 + age * 100.0) * _unit, Color("b75ad5"), fade * .38)
	for i in range(5):
		_arc(point, (100.0 - age * 70.0 + i * 10.0) * _unit, age * (2.0 + i), age * (2.0 + i) + TAU * .8, Color("c87adf"), fade * .65, 3.0 * _unit, .75)
	for i in range(20):
		var ray: Vector2 = Vector2.from_angle(i * TAU / 20.0 + direction.angle())
		_diamond(point + ray * age * (90.0 + _hash(i) * 100.0) * _unit, Vector2(3, 9) * _unit * fade, i + age * 4.0, Color(Color("9253ab"), fade), true)

# Tombstone Tremor: markers rise in sequence as the ground wave reaches them.
func _grave_tombstones(start: Vector2, target: Vector2, release: float, contact: float) -> void:
	for i in range(1, 13):
		var u: float = float(i) / 12.0
		var age: float = _time - lerpf(release, contact, u)
		if age < 0.0 or age > .8:
			continue
		var fade: float = _fade(age, .8)
		var point: Vector2 = start.lerp(target, u)
		var height: float = (20.0 + minf(age, .18) * 110.0) * _unit * fade
		var width: float = 15.0 * _unit
		var marker := PackedVector2Array([point + Vector2(-width, 0), point + Vector2(-width, -height * .7), point + Vector2(-width * .65, -height), point + Vector2(width * .65, -height), point + Vector2(width, -height * .7), point + Vector2(width, 0)])
		_line(marker, Color(Color("b4a1a0"), fade * .75), 3.0 * _unit, "add")
		for spark in range(3):
			var at: Vector2 = point + Vector2((float(spark) - 1.0) * width * .5, -height - age * (20.0 + float(spark) * 9.0) * _unit)
			_diamond(at, Vector2(2.0, 7.0) * _unit * fade, float(spark), Color(Color("c29bd4"), fade * .65), true)

func _grave_faultline(start: Vector2, target: Vector2, release: float, contact: float) -> void:
	for i in range(1, 17):
		var u: float = float(i) / 16.0
		var age: float = _time - lerpf(release, contact, u)
		if age < 0.0 or age > .8:
			continue
		var point: Vector2 = start.lerp(target, u)
		_rock(point, age, 220 + i, 1.6, true)
		_dust(point, age, .8, 250 + i, 1.6)
		_broken_ring(point, (10.0 + age * 55.0) * _unit, .28, Color("aa75b3"), _fade(age, .8) * .45, 2.0 * _unit)

func _grave_terra_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, 1.0)
	if fade <= 0.0:
		return
	for i in range(4):
		_broken_ring(point, (20.0 + age * (125.0 + i * 35.0)) * _unit, .25, Color("b2a08a"), fade * .6, (3.0 - i * .4) * _unit)
	for i in range(18):
		_rock(point, age, 300 + i, 2.0, true)
	for i in range(10):
		_dust(point, age, 1.0, 330 + i, 1.8)

func _diver_charge(point: Vector2, amount: float, gene: String) -> void:
	var color := Color("ba72dc") if gene == "Umbra" else Color("72e9f0")
	_light(point, (90.0 + amount * 140.0) * _unit, color, amount * .4)
	for i in range(5):
		var angle: float = _time * (2.4 if i % 2 == 0 else -1.8)
		_arc(point, (25.0 + i * 12.0 + amount * 15.0) * _unit, angle, angle + TAU * .8, color, amount * .65, 2.5 * _unit, .65)
	for i in range(12):
		var phase: float = fposmod(_time * 1.1 + i / 12.0, 1.0)
		var at: Vector2 = point + Vector2.from_angle(i * TAU / 12.0 + _time) * (65.0 - phase * 48.0) * _unit
		_diamond(at, Vector2(2, 6) * _unit, i, Color(color, amount * sin(phase * PI) * .7), true)

# Catalog Pressure Jet: sampled launch rings and bubbles at the jet front.
func _diver_pressure_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (24.0 + age * (120.0 + float(ring) * 26.0)) * _unit
		var points := PackedVector2Array()
		for i in range(49):
			var angle: float = float(i) * TAU / 48.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("82eef1"), fade * .6), (3.2 - float(ring) * .5) * _unit, "add")
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0
		var point: Vector2 = feet + Vector2(cos(angle) * (25.0 + age * 120.0), sin(angle) * (5.0 + age * 24.0) - age * (20.0 + float(i % 3) * 10.0)) * _unit
		_arc(point, (3.0 + float(i % 3) * 2.0) * _unit, 0.0, TAU, Color("c6ffff"), fade * .7, 1.7 * _unit, .7)

func _diver_pressure_bubbles(point: Vector2, direction: Vector2, opacity: float) -> void:
	var normal: Vector2 = direction.orthogonal()
	for i in range(12):
		var phase: float = fposmod(_time * 1.2 + float(i) * .19, 1.0)
		var at: Vector2 = point - direction * phase * 80.0 * _unit + normal * sin(float(i) * 2.0 + _time * 4.0) * (10.0 + phase * 24.0) * _unit
		_arc(at, (3.0 + float(i % 3) * 2.5) * _unit, 0.0, TAU, Color("c5ffff"), opacity * (1.0 - phase) * .8, 1.8 * _unit, .7)

# Piston Breaker: cosmetic hydraulic launch and sampled claw accents.
func _diver_piston_launch(home: Vector2, age: float) -> void:
	var fade: float = _fade(age, .65)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (22.0 + age * (105.0 + float(ring) * 26.0)) * _unit
		var points := PackedVector2Array()
		for i in range(49):
			var angle: float = float(i) * TAU / 48.0
			points.append(home + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("7edee8"), fade * .58), (3.0 - float(ring) * .5) * _unit, "add")

func _diver_piston_arcs(point: Vector2, direction: Vector2, frame: float) -> void:
	var fade: float = smoothstep(15.0, 19.0, frame) * (1.0 - smoothstep(30.0, 34.0, frame))
	for i in range(4):
		var turn: float = direction.angle() + _time * (1.5 if i % 2 == 0 else -1.2) + float(i) * .3
		var color := Color("b7fcff") if i % 2 == 0 else Color("96b5dd")
		_arc(point, (22.0 + float(i) * 14.0) * _unit, turn, turn + 1.35, color, fade * .65, (3.5 - float(i) * .5) * _unit, .8)

func _diver_jet(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < .01:
		return
	var normal: Vector2 = delta.normalized().orthogonal()
	for strand in range(4):
		var points := PackedVector2Array()
		for i in range(20):
			var u: float = float(i) / 19.0
			points.append(start.lerp(end, u) + normal * sin(u * 24.0 - _time * 9.0 + strand * PI * .5) * (8.0 + 23.0 * u) * _unit)
		_line(points, Color(Color("a4ffff"), opacity * .62), 3.0 * _unit, "add")
	for i in range(16):
		var phase: float = fposmod(_time * 1.5 + i * .17, 1.0)
		var at: Vector2 = start.lerp(end, phase) + normal * sin(i * 3.2) * 30.0 * phase * _unit
		_arc(at, (3.0 + phase * 6.0) * _unit, 0.0, TAU, Color("b5ffff"), opacity * .6, 1.5 * _unit, 1.0)

# Hadal Grasp: clock-sampled release seal and tendrils at the advancing front.
func _diver_hadal_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (25.0 + age * (115.0 + float(ring) * 25.0)) * _unit
		for segment in range(8):
			var points := PackedVector2Array()
			for i in range(7):
				var angle: float = float(segment) * TAU / 8.0 + float(i) * .09 + age * .3
				points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
			_line(points, Color(Color("a968c9"), fade * .6), (3.2 - float(ring) * .5) * _unit, "add")

func _diver_hadal_tendrils(point: Vector2, direction: Vector2, opacity: float, reach: float) -> void:
	var normal: Vector2 = direction.orthogonal()
	var spread: float = lerpf(52.0, 20.0, reach)
	for i in range(6):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var points := PackedVector2Array()
		for j in range(13):
			var u: float = float(j) / 12.0
			var lateral: float = side * (spread * (1.0 - u) + sin(u * PI + _time * 4.0 + float(i)) * 8.0)
			points.append(point - direction * (1.0 - u) * (40.0 + float(i / 2) * 12.0) * _unit + normal * lateral * _unit)
		_line(points, Color(Color("d29ae8"), opacity * .65), (3.2 - float(i % 3) * .5) * _unit, "add")

func _diver_shadow(start: Vector2, end: Vector2, opacity: float) -> void:
	for i in range(9):
		var phase: float = fposmod(_time * .75 + i * .19, 1.0)
		var at: Vector2 = start.lerp(end, phase) + Vector2(0, sin(i * 3.0 + _time * 4.0) * 18.0) * _unit
		_stamp("smoke", at, Vector2.ONE * (30.0 + phase * 55.0) * _unit, _time + i, Color(Color("301844"), opacity * .55))

func _diver_impact(point: Vector2, age: float, gene: String) -> void:
	var fade: float = _fade(age, 1.0)
	if fade <= 0.0:
		return
	var color := Color("ce8beb") if gene == "Umbra" else Color("9bffff")
	for i in range(4):
		_arc(point, (18.0 + age * (125.0 + i * 30.0)) * _unit, age * (i + 1.0), age * (i + 1.0) + TAU * .8, color, fade * .65, 3.0 * _unit, .5 if gene == "Aqua" else .85)
	for i in range(18):
		var ray := Vector2.from_angle(i * TAU / 18.0 + _hash(i) * .2)
		var at: Vector2 = point + ray * age * (80.0 + _hash(i + 40) * 120.0) * _unit
		_diamond(at, Vector2(2.5, 8) * _unit * fade, i + age * 4.0, Color(color, fade * .85), true)

func _king_charge(point: Vector2, amount: float, gene: String) -> void:
	var color := Color("a970d4") if gene == "Umbra" else (Color("c5a57b") if gene == "Terra" else Color("e5bb79"))
	_light(point, (90.0 + amount * 150.0) * _unit, color, amount * .4)
	for i in range(6):
		var rotation: float = _time * (1.8 if i % 2 == 0 else -1.4)
		_arc(point, (18.0 + i * 11.0 + amount * 18.0) * _unit, rotation, rotation + TAU * .73, color, amount * .65, 2.2 * _unit, .8)
	for i in range(12):
		var angle: float = i * TAU / 12.0 + _time * 1.1
		var at: Vector2 = point + Vector2.from_angle(angle) * (55.0 + 20.0 * amount) * _unit
		_diamond(at, Vector2(2.0, 8.0) * _unit, angle, Color(color, amount * .7), true)

# Royal Eclipse accents are scoped to the catalog clip, not the legacy attack.
func _king_royal_seal(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .85)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (30.0 + age * (120.0 + float(ring) * 24.0)) * _unit
		for segment in range(8):
			var points := PackedVector2Array()
			for i in range(7):
				var angle: float = float(segment) * TAU / 8.0 + float(i) * .09 + age * .3
				points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
			_line(points, Color(Color("ad70df"), fade * .6), (3.5 - float(ring) * .6) * _unit, "add")
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 + age * .5
		var point: Vector2 = feet + Vector2(cos(angle), sin(angle) * .2) * (28.0 + age * 140.0) * _unit
		_diamond(point, Vector2(3.0, 9.0) * _unit * fade, angle, Color(Color("e0b5ff"), fade * .75), true)

func _king_royal_fragments(point: Vector2, direction: Vector2, opacity: float) -> void:
	for i in range(5):
		var turn: float = direction.angle() + _time * (1.2 if i % 2 == 0 else -1.0) + float(i) * .35
		_arc(point, (30.0 + float(i) * 13.0) * _unit, turn, turn + 1.1, Color("dfb2ff"), opacity * .6, (3.8 - float(i) * .5) * _unit, .8)

func _king_eclipse(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < .01:
		return
	var normal: Vector2 = delta.normalized().orthogonal()
	for i in range(10):
		var u: float = float(i) / 10.0
		var at: Vector2 = start.lerp(end, u)
		_arc(at, (14.0 + u * 35.0) * _unit, _time * 2.0 + i, _time * 2.0 + i + TAU * .75, Color("be82e4"), opacity * .55, 3.0 * _unit, .65)
	for strand in range(5):
		var points := PackedVector2Array()
		for j in range(16):
			var u: float = float(j) / 15.0
			points.append(start.lerp(end, u) + normal * sin(u * 18.0 - _time * 6.0 + strand * 1.2) * (10.0 + u * 28.0) * _unit)
		_line(points, Color(Color("b56bdf"), opacity * .5), 3.0 * _unit, "add")

# Sovereign Drive: presentation-only launch ring and sampled staff-tip arcs.
func _king_drive_launch(home: Vector2, age: float) -> void:
	var fade: float = _fade(age, .65)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (22.0 + age * (100.0 + float(ring) * 25.0)) * _unit
		var points := PackedVector2Array()
		for i in range(49):
			var angle: float = float(i) * TAU / 48.0
			points.append(home + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("c8a070"), fade * .55), (3.0 - float(ring) * .5) * _unit, "add")

func _king_drive_arcs(point: Vector2, direction: Vector2, frame: float) -> void:
	var fade: float = smoothstep(15.0, 19.0, frame) * (1.0 - smoothstep(30.0, 34.0, frame))
	for i in range(4):
		var turn: float = direction.angle() + _time * (1.5 if i % 2 == 0 else -1.2) + float(i) * .3
		var color := Color("f2c98c") if i % 2 == 0 else Color("c194e6")
		_arc(point, (22.0 + float(i) * 14.0) * _unit, turn, turn + 1.35, color, fade * .65, (3.5 - float(i) * .5) * _unit, .8)

# Crownfall Rupture (Skeleton King, Terra): one finished attack on one clock.
# Reason: the earlier build placed its wave, crowns and ground pieces one segment at a
# time, and the eruption finished too fast to read. Plan: one front travels from the
# Crownfall Rupture, 96 frames at 24 fps (4.0 s). Contact is frame 30 and the clip ends at
# frame 96, so one contact-based age runs the whole eruption: 0.0-0.8 crowns rise and hold,
# 0.8-1.8 they dissolve into motes, fissures run out 0.1-0.7 and cool until 2.75, embers
# drift off the cracks, rays and arcs flare then fade, and dust and light settle at the end.
const CROWNFALL_CROWNS := 12
const CROWNFALL_SHARDS := 10
const CROWNFALL_RAYS := 8
const CROWNFALL_ARCS := 4
const CROWNFALL_FISSURES := 6
const CROWNFALL_EMBERS := 14
const CROWNFALL_LIFE := 2.75  # (96 - 30) / 24, contact to clip end
const CROWNFALL_HOLD := 0.8
const CROWNFALL_DISSOLVE := 1.8

func _king_crownfall_clip(spec: Dictionary) -> bool:
	return _king and str(spec.get("vfx_style", "")) == "king_crownfall_rupture"

func _king_crownfall_rupture(start: Vector2, target: Vector2, release: float, contact: float) -> void:
	var travel: float = clampf((_time - release) / maxf(contact - release, 0.001), 0.0, 1.0)
	var age: float = _time - contact
	if age < 0.0:
		_crownfall_front(start, target, travel, _time - release)
	elif age < CROWNFALL_LIFE:
		_crownfall_eruption(start, target, age)

# The travelling front: one ridge with a trailing dust band and a crackling tip.
func _crownfall_front(start: Vector2, target: Vector2, travel: float, launch_age: float) -> void:
	if travel <= 0.0:
		return
	var normal: Vector2 = (target - start).normalized().orthogonal()
	var points := PackedVector2Array()
	for i in range(13):
		var u: float = travel * float(i) / 12.0
		points.append(start.lerp(target, u) + normal * sin(float(i) * 4.3 + _time * 3.0) * 2.5 * _unit)
	var tip: Vector2 = points[points.size() - 1]
	_line(points, Color(Color("8d7a62"), 0.22), 16.0 * _unit)
	_line(points, Color(Color("2b202a"), 0.85), 5.0 * _unit)
	_line(points, Color(_tint, 0.75), 1.3 * _unit, "add")
	_electric(tip + normal * 7.0 * _unit, tip - normal * 7.0 * _unit, 0.8, int(floor(_time * 12.0)))
	if launch_age < 0.45:
		_broken_ring(start, (10.0 + launch_age * 80.0) * _unit, 0.25, _tint, 1.0 - launch_age / 0.45, 1.4 * _unit)

# The eruption: one crest of twelve crowns, a hold, a dissolve, then fissures, embers and light
# that cool and settle by the clip end.
func _crownfall_eruption(start: Vector2, target: Vector2, age: float) -> void:
	var rise: float = minf(age, 0.2) / 0.2
	var dissolve: float = smoothstep(CROWNFALL_HOLD, CROWNFALL_DISSOLVE, age)
	var fade: float = _fade(age, CROWNFALL_LIFE)
	var normal: Vector2 = (target - start).normalized().orthogonal()
	var stature := PackedFloat32Array()
	for k in range(CROWNFALL_CROWNS):
		stature.append(0.85 + 0.3 * _hash(k + 900))
	var crest := PackedVector2Array()
	var ground := PackedVector2Array()
	for j in range(CROWNFALL_CROWNS * 4 + 1):
		var u: float = float(j) / float(CROWNFALL_CROWNS * 4)
		var k: int = mini(int(floor(u * CROWNFALL_CROWNS)), CROWNFALL_CROWNS - 1)
		var centre: float = (float(k) + 0.5) / float(CROWNFALL_CROWNS)
		var spike: float = maxf(0.0, 1.0 - absf(u - centre) * CROWNFALL_CROWNS * 2.0)
		var base: Vector2 = start.lerp(target, u) + normal * sin(float(j) * 0.7) * 1.5 * _unit
		ground.append(base)
		crest.append(base + Vector2(0, -(18.0 + 92.0 * spike) * stature[k] * rise * (1.0 - 0.3 * dissolve)) * _unit)
	_line(ground, Color(Color("2b202a"), fade * 0.6), 4.0 * _unit)
	_line(crest, Color(Color("9b5fd6"), fade * 0.45), 9.0 * _unit, "add")
	_line(crest, Color(Color("d6b48a"), fade * 0.8), 3.0 * _unit, "add")
	for k in range(CROWNFALL_CROWNS):
		var u: float = (float(k) + 0.5) / float(CROWNFALL_CROWNS)
		var top: Vector2 = start.lerp(target, u) + Vector2(0, -110.0 * stature[k] * rise * (1.0 - 0.3 * dissolve)) * _unit
		for m in range(3):
			var drift: float = _hash(k * 7 + m + 1200)
			var rising: float = minf(age, 2.0) * (40.0 + drift * 60.0)
			var at: Vector2 = top + Vector2((drift - 0.5) * 24.0, -rising) * _unit
			var mote_alpha: float = dissolve * (1.0 - smoothstep(2.0, CROWNFALL_LIFE, age)) * 0.85
			_diamond(at, Vector2(1.6, 4.5) * _unit, float(m) + float(k), Color(Color("e6c8ff"), mote_alpha), true)
	# Shards fly on a ballistic arc for 0.9 s, land on the ground and fade out.
	var flight: float = minf(age, 0.9)
	for s in range(CROWNFALL_SHARDS):
		var angle: float = -PI * 0.5 + (_hash(s + 1000) - 0.5) * 2.4
		var speed: float = 150.0 + _hash(s + 1100) * 120.0
		var at: Vector2 = target + Vector2(cos(angle) * speed * flight, sin(angle) * speed * flight + 210.0 * flight * flight) * _unit
		var shard_alpha: float = fade * 0.8 * (1.0 - smoothstep(0.9, 1.9, age))
		_diamond(at, Vector2(2.0, 8.0) * _unit * (1.0 - 0.4 * flight), angle + PI * 0.5, Color(Color("f2d6a0"), shard_alpha), true)
	for i in range(CROWNFALL_ARCS):
		var turn: float = float(i) * 1.7 + _time * (2.0 if i % 2 == 0 else -1.6)
		var arc_color := Color("f2d6a0") if i % 2 == 0 else Color("c194e6")
		var arc_alpha: float = 0.6 * (1.0 - smoothstep(0.8, 2.0, age))
		_arc(target, (26.0 + float(i) * 12.0 + minf(age, 0.8) * 110.0) * _unit, turn, turn + 1.2, arc_color, arc_alpha, (2.6 - float(i) * 0.4) * _unit, 0.35)
	# Rays flare out in the first half second, then fade.
	var reach: float = 18.0 + minf(age, 0.5) * 170.0
	var ray_alpha: float = 0.45 * (1.0 - smoothstep(0.5, 1.5, age))
	for r in range(CROWNFALL_RAYS):
		var dir: Vector2 = Vector2.from_angle(float(r) * TAU / float(CROWNFALL_RAYS) + 0.2)
		_line(PackedVector2Array([target + dir * 18.0 * _unit, target + dir * reach * _unit]), Color(Color("c79cf0"), ray_alpha), 2.0 * _unit, "add")
	for k in range(16):
		_rock(start.lerp(target, (float(k) + 0.5) / 16.0), age, 700 + k, 1.4, true)
	for k in range(10):
		_dust(start.lerp(target, (float(k) + 0.5) / 10.0), age, CROWNFALL_LIFE, 740 + k, 1.5)
	var impact := Color("b9a487")
	_light(target, (120.0 + minf(age, 0.8) * 150.0) * _unit, impact, fade * 0.32)
	var ring_alpha: float = 0.65 * (1.0 - smoothstep(0.6, 1.6, age))
	for i in range(5):
		_broken_ring(target, (20.0 + minf(age, 1.0) * (125.0 + float(i) * 28.0)) * _unit, 0.3, impact, ring_alpha, 3.0 * _unit)
	for i in range(8):
		_rock(target, age, 760 + i, 1.9, true)
	_crownfall_fissures(target, age)
	_crownfall_embers(target, age)

# Fissures: six glowing cracks run out along the ground from the impact, then cool to nothing.
func _crownfall_fissures(target: Vector2, age: float) -> void:
	var grow: float = smoothstep(0.1, 0.7, age)
	var heat: float = 1.0 - smoothstep(0.7, CROWNFALL_LIFE, age)
	if grow <= 0.0 or heat <= 0.0:
		return
	for f in range(CROWNFALL_FISSURES):
		var side: float = 1.0 if f < 3 else -1.0
		var spread: float = float(f % 3 - 1) * 0.35 + (_hash(f + 1300) - 0.5) * 0.2
		var dir := Vector2(side * cos(spread), sin(spread) * 0.45).normalized()
		var length: float = (90.0 + _hash(f + 1310) * 90.0) * grow * _unit
		var crack := PackedVector2Array()
		for j in range(9):
			var u: float = float(j) / 8.0
			crack.append(target + dir * length * u + Vector2(0, sin(u * 9.0 + float(f)) * 4.0 * u) * _unit)
		var flicker: float = 0.8 + 0.2 * sin(_time * 18.0 + float(f) * 2.3)
		_line(crack, Color(Color("2b1a14"), heat * 0.7), 4.0 * _unit)
		_line(crack, Color(Color("ff8a3d"), heat * 0.8 * flicker), 1.6 * _unit, "add")
		_stamp("glow", crack[crack.size() - 1], Vector2(14.0, 6.0) * _unit, 0.0, Color(Color("ffb070"), heat * grow * 0.6 * flicker), "add")

# Embers lift off the cracks in a band along the fissures, each for about 1.2-2.0 s.
func _crownfall_embers(target: Vector2, age: float) -> void:
	for e in range(CROWNFALL_EMBERS):
		var launch: float = 0.25 + _hash(e + 1400) * 1.0
		var life: float = 1.2 + _hash(e + 1500) * 0.8
		var t: float = age - launch
		if t <= 0.0 or t >= life:
			continue
		var side: float = (_hash(e + 1600) - 0.5) * 220.0
		var rise: float = t * (34.0 + _hash(e + 1700) * 42.0)
		var sway: float = sin(t * 5.0 + float(e)) * 10.0
		var at: Vector2 = target + Vector2(side + sway, -6.0 - rise) * _unit
		var alpha: float = sin(clampf(t / life, 0.0, 1.0) * PI) * 0.9
		_stamp("spark", at, Vector2(3.0, 3.0) * _unit, 0.0, Color(Color("ffb070"), alpha), "add")

func _king_faultline(start: Vector2, target: Vector2, release: float, contact: float) -> void:
	for i in range(1, 17):
		var u: float = float(i) / 16.0
		var age: float = _time - lerpf(release, contact, u)
		if age < 0.0 or age > .85:
			continue
		var point: Vector2 = start.lerp(target, u)
		_rock(point, age, 410 + i, 1.8, true)
		_dust(point, age, .85, 430 + i, 1.7)
		_broken_ring(point, (14.0 + age * 60.0) * _unit, .25, Color("b79e81"), _fade(age, .85) * .55, 2.5 * _unit)

func _king_impact(point: Vector2, age: float, gene: String) -> void:
	var fade: float = _fade(age, 1.0)
	if fade <= 0.0:
		return
	var color := Color("c78de9") if gene == "Umbra" else (Color("b9a487") if gene == "Terra" else Color("f0c98e"))
	_light(point, (120.0 + age * 150.0) * _unit, color, fade * .32)
	for i in range(5):
		_broken_ring(point, (20.0 + age * (125.0 + i * 28.0)) * _unit, .3 if gene == "Terra" else .8, color, fade * .65, 3.0 * _unit)
	for i in range(20):
		if gene == "Terra":
			_rock(point, age, 500 + i, 1.9, true)
			if i < 10:
				_dust(point, age, 1.0, 530 + i, 1.7)
		else:
			var ray := Vector2.from_angle(i * TAU / 20.0 + _hash(i) * .2)
			var at: Vector2 = point + ray * age * (75.0 + _hash(i + 32) * 140.0) * _unit
			_diamond(at, Vector2(3.0, 9.0) * _unit * fade, i + age * 4.0, Color(color, fade * .8), true)

# Hellfire Reaping: cosmetic embers around the release and traveling wave.
func _cavalier_hellfire_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (24.0 + age * (125.0 + float(ring) * 25.0)) * _unit
		var points := PackedVector2Array()
		for i in range(49):
			var angle: float = float(i) * TAU / 48.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("ff853d"), fade * .6), (3.5 - float(ring) * .6) * _unit, "add")
	for i in range(16):
		var angle: float = float(i) * TAU / 16.0
		var point: Vector2 = feet + Vector2(cos(angle) * (25.0 + age * 120.0), sin(angle) * (5.0 + age * 24.0) - age * (20.0 + float(i % 4) * 12.0)) * _unit
		_diamond(point, Vector2(2.5, 8.0) * _unit * fade, angle, Color(Color("ffc06b"), fade * .8), true)

func _cavalier_hellfire_sparks(point: Vector2, direction: Vector2, opacity: float) -> void:
	var normal: Vector2 = direction.orthogonal()
	for i in range(14):
		var phase: float = fposmod(_time * 1.4 + float(i) * .17, 1.0)
		var at: Vector2 = point - direction * phase * 90.0 * _unit + normal * sin(float(i) * 2.1 + _time * 4.0) * (8.0 + phase * 30.0) * _unit
		_diamond(at, Vector2(2.5, 9.0) * _unit * (1.0 - phase * .5), direction.angle(), Color(Color("ffab52"), opacity * (1.0 - phase) * .85), true)

# Reaper's Eclipse: distinctive clock-sampled arcs and attacker-ground sigil.
func _cavalier_eclipse_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .75)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (28.0 + age * (110.0 + float(ring) * 30.0)) * _unit
		var points := PackedVector2Array()
		for i in range(49):
			var angle: float = float(i) * TAU / 48.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("a35de0"), fade * .55), (3.0 - float(ring) * .5) * _unit, "add")
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 + age * .5
		var point: Vector2 = feet + Vector2(cos(angle), sin(angle) * .2) * (25.0 + age * 130.0) * _unit
		_diamond(point, Vector2(2.5, 8.0) * _unit * fade, angle, Color(Color("d5adff"), fade * .7), true)

func _cavalier_eclipse_arc(point: Vector2, direction: Vector2, opacity: float) -> void:
	for i in range(4):
		var turn: float = direction.angle() + _time * (1.4 if i % 2 == 0 else -1.2) + float(i) * .4
		_arc(point, (28.0 + float(i) * 13.0) * _unit, turn, turn + 1.3, Color("d8a9ff"), opacity * .55, (3.0 - float(i) * .4) * _unit, .8)

func _cavalier_charge(point: Vector2, amount: float, gene: String) -> void:
	var color := Color("c5ab91") if gene == "Terra" else (Color("d6d4ff") if gene == "Aether" else Color("c884fa"))
	_light(point, (110.0 + amount * 170.0) * _unit, color, amount * .45)
	for ring in range(6):
		var rotation: float = _time * (2.0 if ring % 2 == 0 else -1.6)
		_arc(point, (20.0 + ring * 12.0 + amount * 18.0) * _unit, rotation, rotation + TAU * .75, color, amount * .65, 2.5 * _unit, .8)
	for i in range(16):
		var phase: float = fposmod(_time + i / 16.0, 1.0)
		var at: Vector2 = point + Vector2.from_angle(i * TAU / 16.0 + _time) * (85.0 - phase * 65.0) * _unit
		_diamond(at, Vector2(2, 8) * _unit, i, Color(color, amount * sin(phase * PI) * .8), true)

func _cavalier_crescent(start: Vector2, end: Vector2, opacity: float, gene: String) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < .01:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	var tint := Color("e1a7ff") if gene == "Pyro" else Color("a771db")
	for strand in range(7):
		var points := PackedVector2Array()
		for i in range(20):
			var u: float = float(i) / 19.0
			var wave: float = sin(u * 17.0 - _time * 8.0 + strand * 1.2) * (7.0 + u * 25.0)
			points.append(start.lerp(end, u) + normal * (wave + (strand - 3.0) * 8.0 * u) * _unit)
		_line(points, Color(tint, opacity * (.55 if strand % 2 else .3)), (2.5 + strand % 2 * 3.0) * _unit, "add")
	for i in range(12):
		var phase: float = fposmod(_time * 1.1 + i * .19, 1.0)
		_stamp("smoke", start.lerp(end, phase) + normal * sin(i * 2.0 + _time * 3.0) * 18.0 * _unit, Vector2.ONE * (35.0 + phase * 65.0) * _unit, i + _time, Color(Color("392043"), opacity * .48))
	for ring in range(3):
		_arc(end, (35.0 + ring * 12.0) * _unit, direction.angle() - 1.6, direction.angle() + 1.6, tint, opacity * .8, (5.0 - ring) * _unit, 1.0)

# Aether-only blade accents follow the sampled scythe socket, not a fixed HUD point.
func _cavalier_phantom_blade(point: Vector2, direction: Vector2, frame: float) -> void:
	var fade: float = smoothstep(15.0, 19.0, frame) * (1.0 - smoothstep(30.0, 34.0, frame))
	for i in range(3):
		var angle: float = direction.angle() - 1.1 + float(i) * .22 + sin(_time * 6.0) * .15
		_arc(point, (30.0 + float(i) * 16.0) * _unit, angle, angle + 1.6, Color("d9d5ff"), fade * .7, (4.0 - float(i) * .6) * _unit, .8)

func _cavalier_gallop(point: Vector2, direction: Vector2, frame: float) -> void:
	var fade: float = smoothstep(10.0, 16.0, frame) * (1.0 - smoothstep(30.0, 40.0, frame))
	for i in range(9):
		var behind: Vector2 = point - direction * (25.0 + i * 24.0) * _unit
		var points := PackedVector2Array([behind + Vector2(0, -30 - i * 3) * _unit, behind - direction * 55.0 * _unit + Vector2(0, -30 + sin(i + _time * 8.0) * 12.0) * _unit])
		_line(points, Color(Color("c9c4ff"), fade * .5), (2.0 + i % 3) * _unit, "add")
		if i % 2 == 0:
			_stamp("smoke", behind, Vector2(50, 24) * _unit, 0.0, Color(Color("9e8dc5"), fade * .18))
			var spark: Vector2 = behind + Vector2(sin(_time * 5.0 + i) * 8.0, -8.0 - float(i) * 2.0) * _unit
			_diamond(spark, Vector2(2.0, 6.0) * _unit, direction.angle(), Color(Color("e2dcff"), fade * .65), true)

func _cavalier_stampede(start: Vector2, target: Vector2, release: float, contact: float) -> void:
	for i in range(1, 13):
		var u: float = float(i) / 12.0
		var age: float = _time - lerpf(release, contact, u)
		if age < 0.0 or age > .8:
			continue
		var point: Vector2 = start.lerp(target, u)
		_broken_ring(point, (15.0 + age * 75.0) * _unit, .23, Color("b9ab9d"), _fade(age, .8) * .7, 3.0 * _unit)
		_dust(point, age, .8, 610 + i, 1.8)
		# Each spectral hoof mark appears only when its wave segment arrives.
		var fade: float = _fade(age, .8)
		var hoof := PackedVector2Array()
		for arc_step in range(17):
			var angle: float = PI * .18 + float(arc_step) * PI * 1.64 / 16.0
			hoof.append(point + Vector2(cos(angle) * 16.0, sin(angle) * 6.0) * _unit)
		_line(hoof, Color(Color("b993e4"), fade * .65), 2.5 * _unit, "add")
		for spark in range(3):
			var at: Vector2 = point + Vector2((float(spark) - 1.0) * 9.0, -age * (28.0 + float(spark) * 8.0)) * _unit
			_diamond(at, Vector2(2.0, 6.0) * _unit * fade, float(spark), Color(Color("d5b8ef"), fade * .7), true)

func _cavalier_impact(point: Vector2, age: float, gene: String) -> void:
	var fade: float = _fade(age, 1.1)
	if fade <= 0.0:
		return
	var color := Color("d9caff") if gene == "Aether" else (Color("c0ae98") if gene == "Terra" else Color("cf90fa"))
	_light(point, (140.0 + age * 140.0) * _unit, color, fade * .4)
	for i in range(6):
		_broken_ring(point, (18.0 + age * (130.0 + i * 25.0)) * _unit, .25 if gene == "Terra" else .8, color, fade * .68, 3.0 * _unit)
	for i in range(24):
		if gene == "Terra":
			_rock(point, age, 650 + i, 1.8, true)
			if i < 10:
				_dust(point, age, 1.0, 680 + i, 1.7)
		else:
			var ray := Vector2.from_angle(i * TAU / 24.0 + _hash(i) * .2)
			var at: Vector2 = point + ray * age * (90.0 + _hash(i + 60) * 150.0) * _unit
			_diamond(at, Vector2(3.0, 9.0) * _unit * fade, i + age * 5.0, Color(color, fade * .85), true)

# Pyro-only low pressure rings around the attacker's feet presentation anchor.
func _serpent_breath_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (35.0 + age * (95.0 + float(ring) * 32.0)) * _unit
		var points := PackedVector2Array()
		for i in range(49):
			var angle: float = float(i) * TAU / 48.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("b54316") if ring % 2 else Color("e98132"), fade * .58), (3.0 - float(ring) * .5) * _unit, "add")
	for i in range(14):
		var angle: float = float(i) * TAU / 14.0
		var point: Vector2 = feet + Vector2(cos(angle), sin(angle) * .2) * (28.0 + age * 140.0) * _unit
		_diamond(point, Vector2(2.5, 8.0) * _unit * fade, angle, Color(Color("e9762a"), fade * .7), true)

func _serpent_charge(point: Vector2, amount: float) -> void:
	_light(point, (85.0 + amount * 150.0) * _unit, Color("b94712"), amount * .4)
	for ring in range(5):
		var rotation: float = _time * (1.8 if ring % 2 == 0 else -2.0)
		_arc(point, (15.0 + ring * 9.0 + amount * 18.0) * _unit, rotation, rotation + TAU * .75, Color("c45b22"), amount * .6, 2.5 * _unit, .8)
	for i in range(12):
		var phase: float = fposmod(_time * 1.2 + i / 12.0, 1.0)
		var at: Vector2 = point + Vector2.from_angle(i * TAU / 12.0 + _time) * (65.0 - phase * 50.0) * _unit
		_diamond(at, Vector2(2.0, 6.0) * _unit, i, Color(Color("de6624"), amount * sin(phase * PI) * .75), true)

func _serpent_breath(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < .01:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	for strand in range(9):
		var points := PackedVector2Array()
		for i in range(20):
			var u: float = float(i) / 19.0
			var spread: float = (strand - 4.0) * (1.0 + u * 7.0)
			var wave: float = sin(u * 16.0 - _time * 8.0 + strand) * (3.0 + u * 20.0)
			points.append(start.lerp(end, u) + normal * (spread + wave) * _unit)
		var tint := Color("df6726") if strand % 3 == 0 else Color("8f2b12")
		_line(points, Color(tint, opacity * (.65 if strand % 3 == 0 else .4)), (3.0 + strand % 3 * 4.0) * _unit, "add")
	for i in range(15):
		var phase: float = fposmod(_time * 1.1 + i * .17, 1.0)
		var at: Vector2 = start.lerp(end, phase) + normal * sin(i * 4.0 + _time * 3.0) * (8.0 + phase * 30.0) * _unit
		_stamp("smoke", at, Vector2.ONE * (24.0 + phase * 65.0) * _unit, i + _time, Color(Color("40241e"), opacity * .4))
		if i % 2 == 0:
			_diamond(at, Vector2(2.0, 6.0) * _unit, i, Color(Color("e36d27"), opacity * sin(phase * PI) * .8), true)
	_light(end, 130.0 * _unit, Color("c04b18"), opacity * .25)

func _serpent_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 1.15)
	if fade <= 0.0:
		return
	_light(point, (130.0 + age * 145.0) * _unit, Color("bd4616"), fade * .38)
	for ring in range(5):
		_broken_ring(point, (20.0 + age * (125.0 + ring * 30.0)) * _unit, .52, Color("c75b24"), fade * .65, 3.5 * _unit)
	for i in range(24):
		var ray := Vector2.from_angle(i * TAU / 24.0 + direction.angle())
		var at: Vector2 = point + ray * age * (85.0 + _hash(i + 20) * 130.0) * _unit + Vector2(0, -age * 20.0) * _unit
		_diamond(at, Vector2(3.0, 8.0) * _unit * fade, i + age * 4.0, Color(Color("d96325"), fade * .8), true)
		if i % 4 == 0:
			_stamp("smoke", at, Vector2.ONE * (25.0 + age * 40.0) * _unit, i, Color(Color("49302a"), fade * .25))

# Crow Reactor's contained pressure, travel and impact are exclusive to this
# preview identity. Every packet is a pure function of the director's time.
func _crow_charge(point: Vector2, amount: float) -> void:
	_light(point, (100.0 + amount * 180.0) * _unit, Color("a6ff37"), amount * .42)
	_stamp("glow", point, Vector2.ONE * (55.0 + amount * 75.0) * _unit, 0.0, Color(Color("61c920"), amount * .38), "add")
	for i in range(6):
		var phase: float = _time * (2.0 if i % 2 == 0 else -1.6)
		var radius: float = (20.0 + i * 11.0 + 15.0 * (1.0 - amount)) * _unit
		_arc(point, radius, phase + i * .2, phase + i * .2 + TAU * .72, Color("b3f76c"), amount * .68, 2.5 * _unit, .7)
	for i in range(18):
		var phase: float = fposmod(_time * 1.3 + i / 18.0, 1.0)
		var angle: float = i * TAU / 18.0 - _time * 1.8
		var at: Vector2 = point + Vector2.from_angle(angle) * (85.0 - phase * 65.0) * _unit
		_diamond(at, Vector2(2.5, 7.0) * _unit, angle, Color(Color("d8ff9a"), amount * sin(phase * PI) * .8), true)
	for i in range(5):
		var phase: float = fposmod(_time * .7 + i * .24, 1.0)
		_stamp("smoke", point + Vector2(sin(_time * 2.0 + i) * 18.0, -phase * 35.0) * _unit, Vector2.ONE * (30.0 + phase * 30.0) * _unit, i + _time, Color(Color("648c36"), amount * sin(phase * PI) * .25))

func _crow_discharge(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < .01:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	# Broad contained column with a dark vapor envelope and bright ion core.
	for i in range(16):
		var u: float = float(i) / 15.0
		var point: Vector2 = start.lerp(end, u)
		_stamp("smoke", point, Vector2(68.0 + u * 44.0, 90.0 + u * 65.0) * _unit, _time * .7 + i, Color(Color("254325"), opacity * .32))
	for strand in range(9):
		var points := PackedVector2Array()
		for i in range(18):
			var u: float = float(i) / 17.0
			var spread: float = (strand - 4.0) * (2.0 + u * 6.0)
			var wave: float = sin(u * 17.0 - _time * 8.0 + strand * 1.1) * (3.0 + u * 15.0)
			points.append(start.lerp(end, u) + normal * (spread + wave) * _unit)
		var color := Color("c4ff68") if strand % 3 == 0 else Color("58bd2b")
		_line(points, Color(color, opacity * (.58 if strand % 3 == 0 else .32)), (4.0 + (strand % 3) * 5.0) * _unit, "add")
	for i in range(9):
		var u: float = fposmod(_time * 1.2 + i / 9.0, 1.0)
		var point: Vector2 = start.lerp(end, u)
		_arc(point, (22.0 + 17.0 * u) * _unit, direction.angle() - 1.45, direction.angle() + 1.45, Color("b4fa70"), opacity * .6, 2.5 * _unit, .75)
	for i in range(22):
		var u: float = fposmod(_time * 1.7 + i * .137, 1.0)
		var point: Vector2 = start.lerp(end, u) + normal * sin(i * 4.3 + _time * 4.0) * (10.0 + u * 42.0) * _unit
		_diamond(point, Vector2(2.0, 6.0) * _unit, i + _time * 3.0, Color(Color("d5ff8c"), opacity * sin(u * PI) * .8), true)
	_light(end, 155.0 * _unit, Color("9af23e"), opacity * .3)

func _crow_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 1.2)
	if fade <= 0.0:
		return
	_light(point, (160.0 + age * 150.0) * _unit, Color("a7fc58"), fade * .42)
	if age < .25:
		_stamp("flare", point, Vector2.ONE * (95.0 + age * 120.0) * _unit, direction.angle(), Color(Color("ddffb1"), _fade(age, .25) * .7), "add")
	# Expanding ion arcs around the impact point. The ranged target is a
	# torso-height aim point, not the defender's feet: do not claim floor contact.
	for i in range(3):
		var phase: float = age * (3.0 if i % 2 == 0 else -3.0) + i * TAU / 3.0
		_arc(point, (28.0 + age * (95.0 + i * 22.0)) * _unit, phase, phase + 2.2, Color("d8ff9a"), fade * .75, (4.0 - i * .6) * _unit, .8)
	for i in range(6):
		_broken_ring(point, (24.0 + age * (130.0 + i * 25.0)) * _unit, .68, Color("a9ec5d"), fade * .7, (3.5 - i * .35) * _unit)
	for i in range(26):
		var ray := Vector2.from_angle(i * TAU / 26.0 + direction.angle() + _hash(i) * .2)
		var at: Vector2 = point + ray * age * (85.0 + _hash(i + 30) * 155.0) * _unit + Vector2(0, age * age * 35.0) * _unit
		_diamond(at, Vector2(3.0, 9.0) * _unit * fade, i + age * 5.0, Color(Color("c8fb85"), fade * .85), true)
		if i % 3 == 0:
			_stamp("smoke", at, Vector2.ONE * (30.0 + age * 55.0) * _unit, i + age, Color(Color("56763c"), fade * .27))

# Blackout Flock uses procedural silhouettes; all geometry is clock-sampled.
func _crow_shadow_charge(point: Vector2, amount: float) -> void:
	_stamp("smoke", point, Vector2.ONE * (75.0 + amount * 120.0) * _unit, _time, Color(Color("211231"), amount * .68))
	_light(point, (70.0 + amount * 110.0) * _unit, Color("814bb7"), amount * .23)
	for i in range(6):
		var phase: float = _time * (1.5 if i % 2 == 0 else -1.2) + i * .6
		_arc(point, (24.0 + i * 13.0) * _unit, phase, phase + PI * 1.35, Color("ae6bdf") if i % 3 else Color("9bdc52"), amount * .7, 2.5 * _unit, .7)
	for i in range(15):
		var phase: float = fposmod(_time * 1.4 + i / 15.0, 1.0)
		var angle: float = i * TAU / 15.0 - _time * 2.0
		var at: Vector2 = point + Vector2.from_angle(angle) * (100.0 - phase * 75.0) * _unit
		_diamond(at, Vector2(2.5, 8.0) * _unit, angle, Color(Color("caa1ea"), amount * sin(phase * PI)), false)

func _crow_shadow_bird(point: Vector2, direction: Vector2, size: float, flap: float, opacity: float) -> void:
	var side: Vector2 = direction.orthogonal()
	var wing: float = .5 + .5 * absf(sin(flap))
	var nose: Vector2 = point + direction * size
	var tail: Vector2 = point - direction * size * .8
	var left_tip: Vector2 = point - direction * size * .6 + side * size * (1.1 + wing)
	var right_tip: Vector2 = point - direction * size * .6 - side * size * (1.1 + wing)
	var ink := Color(Color("271332"), opacity * .9)
	_triangle(nose, point + side * size * .3, tail, ink, ink, ink)
	_triangle(nose, tail, point - side * size * .3, ink, ink, ink)
	_triangle(point, left_tip, tail, ink, ink, ink)
	_triangle(point, tail, right_tip, ink, ink, ink)
	_line(PackedVector2Array([left_tip, point, nose, point, right_tip]), Color(Color("a66cce"), opacity * .65), maxf(1.0, size * .07), "add")

func _crow_shadow_flock(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < .01:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	for i in range(12):
		var u: float = float(i) / 11.0
		var at: Vector2 = start.lerp(end, u)
		_stamp("smoke", at, Vector2.ONE * (55.0 + u * 90.0) * _unit, i + _time, Color(Color("291638"), opacity * .3))
	for i in range(18):
		var u: float = .2 + .8 * fposmod(_time * .42 + float(i) * .137, 1.0)
		var spread: float = sin(float(i) * 7.0 + _time * 2.4) * (12.0 + u * 62.0)
		var at: Vector2 = start.lerp(end, u) + normal * spread * _unit
		_crow_shadow_bird(at, direction, (13.0 + float(i % 5) * 3.0) * _unit, _time * 9.0 + i, opacity * sin(u * PI) * .9)
	for i in range(5):
		var u: float = fposmod(_time * .8 + float(i) / 5.0, 1.0)
		_broken_ring(start.lerp(end, u), (22.0 + u * 25.0) * _unit, .65, Color("8d55bd"), opacity * .5, 2.0 * _unit)

func _crow_shadow_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 1.35)
	if fade <= 0.0:
		return
	_stamp("smoke", point, Vector2.ONE * (150.0 + age * 190.0) * _unit, age, Color(Color("1b1028"), fade * .7))
	_light(point, (150.0 + age * 130.0) * _unit, Color("8843bc"), fade * .3)
	# Shadow-feather fragments spiral outward from the torso-height impact.
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 + direction.angle() + age * 2.0
		var ray := Vector2.from_angle(angle)
		var feather: Vector2 = point + ray * (18.0 + age * (110.0 + float(i % 3) * 25.0)) * _unit
		_diamond(feather, Vector2(4.0, 17.0) * _unit * fade, angle + .6, Color(Color("58366e"), fade * .8), false)
	for i in range(5):
		_broken_ring(point, (35.0 + age * (170.0 + i * 28.0)) * _unit, .85, Color("b579dc"), fade * .75, (4.0 - i * .45) * _unit)
	for i in range(24):
		var ray: Vector2 = Vector2.from_angle(float(i) * TAU / 24.0 + direction.angle())
		var at: Vector2 = point + ray * age * (95.0 + _hash(i) * 155.0) * _unit
		_diamond(at, Vector2(3.0, 12.0) * _unit * fade, ray.angle(), Color(Color("9f71bd") if i % 4 else Color("9ad95a"), fade * .8), false)

# Release pressure expands around the attacker's actual feet, not the target aim.
func _crow_furnace_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .8)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (25.0 + age * (100.0 + float(ring) * 35.0)) * _unit
		var points := PackedVector2Array()
		for i in range(49):
			var angle: float = float(i) * TAU / 48.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .23))
		_line(points, Color(Color("f7ac43") if ring % 2 == 0 else Color("b4df59"), fade * .6), (3.0 - float(ring) * .5) * _unit, "add")
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0
		var point: Vector2 = feet + Vector2(cos(angle), sin(angle) * .23) * (25.0 + age * 140.0) * _unit
		_diamond(point, Vector2(2.5, 7.0) * _unit * fade, angle, Color(Color("ffd071"), fade * .7), true)

# Furnace Vent: broad heated gas, fire and radioactive edge, sampled at time.
func _crow_furnace_charge(point: Vector2, amount: float) -> void:
	_stamp("smoke", point, Vector2.ONE * (65.0 + amount * 145.0) * _unit, _time, Color(Color("4a3b1a"), amount * .5))
	_light(point, (80.0 + amount * 190.0) * _unit, Color("d9f454"), amount * .42)
	_stamp("flare", point, Vector2.ONE * (30.0 + amount * 90.0) * _unit, _time * 2.0, Color(Color("fff1a4"), amount * .65), "add")
	for i in range(6):
		var phase: float = _time * (1.6 if i % 2 == 0 else -1.2) + i * .7
		_arc(point, (26.0 + i * 12.0) * _unit, phase, phase + PI * 1.4, Color("b5e75a") if i % 2 == 0 else Color("f39b3d"), amount * .7, 3.0 * _unit, .72)
	for i in range(18):
		var phase: float = fposmod(_time * 1.5 + float(i) / 18.0, 1.0)
		var angle: float = float(i) * TAU / 18.0 + _time
		var at: Vector2 = point + Vector2.from_angle(angle) * (28.0 + phase * 100.0) * _unit
		_diamond(at, Vector2(2.0, 9.0) * _unit, angle, Color(Color("f4d765"), amount * sin(phase * PI)), false)

func _crow_furnace_plume(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < .01:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	for i in range(18):
		var u: float = float(i) / 17.0
		var point: Vector2 = start.lerp(end, u)
		_stamp("smoke", point, Vector2(80.0 + u * 110.0, 90.0 + u * 160.0) * _unit, _time * .6 + i, Color(Color("43301c"), opacity * .28))
	for strand in range(13):
		var points := PackedVector2Array()
		for i in range(20):
			var u: float = float(i) / 19.0
			var spread: float = (strand - 6.0) * (2.0 + u * 7.0)
			var wave: float = sin(u * 15.0 - _time * 7.0 + strand * 1.2) * (4.0 + u * 20.0)
			points.append(start.lerp(end, u) + normal * (spread + wave) * _unit)
		var color := Color("b6e653") if strand % 5 == 0 else (Color("f8c05b") if strand % 3 == 0 else Color("c85220"))
		_line(points, Color(color, opacity * (.55 if strand % 3 == 0 else .34)), (7.0 + (strand % 4) * 5.0) * _unit, "add")
	for i in range(28):
		var u: float = fposmod(_time * 1.1 + float(i) * .137, 1.0)
		var at: Vector2 = start.lerp(end, u) + normal * sin(i * 4.3 + _time * 3.0) * (8.0 + u * 65.0) * _unit
		_diamond(at, Vector2(2.5, 9.0) * _unit, direction.angle() + .4, Color(Color("f2dd6a") if i % 3 else Color("adf05a"), opacity * sin(u * PI) * .8), false)
	_light(end, 180.0 * _unit, Color("e89937"), opacity * .3)

func _crow_furnace_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 1.5)
	if fade <= 0.0:
		return
	_stamp("smoke", point, Vector2.ONE * (150.0 + age * 180.0) * _unit, age, Color(Color("4a3824"), fade * .52))
	_light(point, (180.0 + age * 150.0) * _unit, Color("f6ad40"), fade * .38)
	if age < .3:
		_stamp("flare", point, Vector2.ONE * (120.0 + age * 160.0) * _unit, direction.angle(), Color(Color("fff0a1"), _fade(age, .3) * .8), "add")
	for i in range(6):
		_broken_ring(point, (35.0 + age * (180.0 + i * 30.0)) * _unit, .55, Color("b3df58") if i % 2 == 0 else Color("ec8038"), fade * .7, (4.0 - i * .4) * _unit)
	for i in range(30):
		var ray := Vector2.from_angle(float(i) * TAU / 30.0 + direction.angle())
		var at: Vector2 = point + ray * age * (90.0 + _hash(i) * 190.0) * _unit + Vector2(0, age * age * 32.0) * _unit
		_diamond(at, Vector2(3.0, 12.0) * _unit * fade, ray.angle(), Color(Color("f6c65b") if i % 4 else Color("a4ed5b"), fade * .9), true)
		if i % 4 == 0:
			_stamp("smoke", at, Vector2.ONE * (25.0 + age * 55.0) * _unit, i + age, Color(Color("55431f"), fade * .28))

# Black Sun is a detached moving projectile, not a beam. Its core, curling
# flames, ring phases and impact all come from the absolute sampled clock.
# Umbra-only launch sigil around the attacker's feet presentation anchor.
func _serpent_black_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, 1.0)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (30.0 + age * (90.0 + float(ring) * 40.0)) * _unit
		var points := PackedVector2Array()
		for i in range(49):
			var angle: float = float(i) * TAU / 48.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("9c537c") if ring % 2 else Color("cc632c"), fade * .55), (3.0 - float(ring) * .5) * _unit, "add")
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 + age * .5
		var point: Vector2 = feet + Vector2(cos(angle), sin(angle) * .2) * (30.0 + age * 135.0) * _unit
		_diamond(point, Vector2(3.0, 9.0) * _unit * fade, angle, Color(Color("a76598"), fade * .7), true)

func _serpent_black_orb(center: Vector2, radius: float, opacity: float) -> void:
	if radius <= .1 or opacity <= .001:
		return
	var pulse: float = 1.0 + .07 * sin(_time * 9.0) + .035 * sin(_time * 17.0)
	radius *= pulse
	_stamp("smoke", center, Vector2.ONE * radius * 2.8, _time * .45, Color(Color("271a2e"), opacity * .48))
	_light(center, radius * 3.1, Color("a94d28"), opacity * .2)
	var core := PackedVector2Array()
	for i in range(32):
		var angle: float = float(i) * TAU / 32.0
		var ripple: float = 1.0 + .045 * sin(angle * 5.0 + _time * 7.0)
		core.append(center + Vector2.from_angle(angle) * radius * ripple)
	_poly(core, Color(Color("100a16"), opacity * .96))
	for i in range(10):
		var angle: float = float(i) * TAU / 10.0 + _time * .55
		var a: Vector2 = Vector2.from_angle(angle)
		var b: Vector2 = Vector2.from_angle(angle + .3 + .13 * sin(_time * 5.0 + i))
		var c: Vector2 = Vector2.from_angle(angle + .52)
		var tip: Vector2 = center + b * radius * (1.25 + .28 * sin(_time * 8.0 + i * 1.7))
		var ink := Color(Color("291426") if i % 2 == 0 else Color("381a1d"), opacity * .9)
		_triangle(center + a * radius * .72, tip, center + c * radius * .78, ink, ink, ink)
	for i in range(7):
		var angle: float = float(i) * TAU / 7.0 - _time * (1.1 if i % 2 == 0 else -.7)
		_arc(center, radius * (.42 + .08 * (i % 4)), angle, angle + .8, Color("d56630") if i % 3 == 0 else Color("71375f"), opacity * .7, maxf(1.0, radius * .045), .8)
	for i in range(8):
		var angle: float = i * TAU / 8.0 + _time * (1.2 if i % 2 == 0 else -.9)
		var at: Vector2 = center + Vector2.from_angle(angle) * radius * (1.1 + .2 * sin(_time * 6.0 + i))
		_diamond(at, Vector2.ONE * radius * .04, angle, Color(Color("e97935"), opacity * .7), false)

func _serpent_black_charge(muzzle: Vector2, forward: Vector2, amount: float) -> void:
	var radius: float = (5.0 + 43.0 * amount) * _unit
	# The edge touches the mouth as it grows rather than engulfing the head.
	var center: Vector2 = muzzle + forward * radius * .72
	_serpent_black_orb(center, radius, clampf(amount * 4.0, 0.0, 1.0))
	for i in range(5):
		var phase: float = _time * (1.4 if i % 2 == 0 else -1.1) + i * .5
		_arc(center, radius * (1.3 + i * .19), phase, phase + PI * 1.25, Color("8b4b75"), amount * .55, 2.0 * _unit, .72)
	for i in range(14):
		var phase: float = fposmod(_time * 1.1 + float(i) / 14.0, 1.0)
		var angle: float = i * TAU / 14.0 - _time * 2.0
		var at: Vector2 = center + Vector2.from_angle(angle) * radius * (2.2 - phase * 1.2)
		_stamp("smoke", at, Vector2.ONE * (10.0 + phase * 17.0) * _unit, angle, Color(Color("382331"), amount * sin(phase * PI) * .35))

func _serpent_black_projectile(launch: Vector2, target: Vector2, reach: float) -> void:
	var delta: Vector2 = target - launch
	var direction: Vector2 = delta.normalized() if delta.length_squared() > .01 else Vector2.RIGHT
	var center: Vector2 = launch.lerp(target, clampf(reach, 0.0, 1.0)) + direction * 48.0 * _unit * (1.0 - reach) * .72
	var normal: Vector2 = direction.orthogonal()
	for i in range(14, 0, -1):
		var u: float = float(i) / 14.0
		var point: Vector2 = center - direction * u * minf(delta.length() * reach, 260.0 * _unit) + normal * sin(_time * 6.0 + i * 1.7) * u * 18.0 * _unit
		_stamp("smoke", point, Vector2.ONE * (42.0 + u * 60.0) * _unit, _time + i, Color(Color("2a1a22"), (1.0 - u) * .34))
		if i % 2 == 0:
			_diamond(point, Vector2(2.0, 8.0) * _unit, direction.angle(), Color(Color("bd5125"), (1.0 - u) * .6), false)
	_serpent_black_orb(center, 48.0 * _unit, 1.0)

func _serpent_black_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 1.8)
	if fade <= 0.0:
		return
	_stamp("smoke", point, Vector2.ONE * (140.0 + age * 220.0) * _unit, age * .6, Color(Color("241824"), fade * .65))
	_light(point, (140.0 + age * 220.0) * _unit, Color("c95728"), fade * .32)
	if age < .26:
		_stamp("flare", point, Vector2.ONE * (90.0 + age * 250.0) * _unit, direction.angle(), Color(Color("ef944a"), _fade(age, .26) * .65), "add")
	for i in range(7):
		_broken_ring(point, (30.0 + age * (150.0 + float(i) * 30.0)) * _unit, .72, Color("8b4963") if i % 2 == 0 else Color("d66b31"), fade * .7, (4.0 - float(i) * .4) * _unit)
	for i in range(30):
		var ray: Vector2 = Vector2.from_angle(float(i) * TAU / 30.0 + direction.angle() + _hash(i) * .25)
		var at: Vector2 = point + ray * age * (100.0 + _hash(i + 31) * 180.0) * _unit + Vector2(0, age * age * 30.0) * _unit
		_diamond(at, Vector2(3.0, 12.0) * _unit * fade, ray.angle(), Color(Color("d76e33") if i % 3 else Color("986285"), fade * .85), false)
		if i % 3 == 0:
			_stamp("smoke", at, Vector2.ONE * (30.0 + age * 55.0) * _unit, age + i, Color(Color("382126"), fade * .28))

# Ember Serpent's Aether coil: celestial wind ribbons, not a second fireball.
# Aether-only launch sigil, centered on the attacker feet presentation anchor.
func _serpent_celestial_floor(feet: Vector2, age: float) -> void:
	var fade: float = _fade(age, .85)
	if fade <= 0.0:
		return
	for ring in range(3):
		var radius: float = (32.0 + age * (100.0 + float(ring) * 34.0)) * _unit
		var points := PackedVector2Array()
		for i in range(49):
			var angle: float = float(i) * TAU / 48.0
			points.append(feet + Vector2(cos(angle) * radius, sin(angle) * radius * .2))
		_line(points, Color(Color("f7dfa0") if ring % 2 else Color("b7e0ff"), fade * .6), (3.0 - float(ring) * .5) * _unit, "add")
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 - age * .5
		var point: Vector2 = feet + Vector2(cos(angle), sin(angle) * .2) * (28.0 + age * 145.0) * _unit
		_diamond(point, Vector2(2.5, 9.0) * _unit * fade, angle, Color(Color("fff0b3"), fade * .75), true)

func _serpent_celestial_charge(point: Vector2, amount: float) -> void:
	_light(point, (70.0 + 150.0 * amount) * _unit, Color("dcecff"), amount * .32)
	for i in range(7):
		var turn: float = _time * (1.2 if i % 2 == 0 else -1.4) + float(i) * .6
		_arc(point, (22.0 + i * 12.0) * _unit, turn, turn + PI * 1.55, Color("f6dc91") if i % 3 == 0 else Color("b6dcf8"), amount * .65, 2.5 * _unit, .7)
	for i in range(18):
		var phase: float = fposmod(_time * 1.1 + float(i) / 18.0, 1.0)
		var angle: float = float(i) * TAU / 18.0 - _time * 1.5
		var at: Vector2 = point + Vector2.from_angle(angle) * (90.0 - phase * 65.0) * _unit
		_diamond(at, Vector2(2.0, 6.0) * _unit, angle, Color(Color("fff3c1"), amount * sin(phase * PI) * .85), false)

func _serpent_celestial_surge(start: Vector2, end: Vector2, opacity: float) -> void:
	var delta: Vector2 = end - start
	if delta.length_squared() < .01:
		return
	var direction: Vector2 = delta.normalized()
	var normal: Vector2 = direction.orthogonal()
	for strand in range(11):
		var points := PackedVector2Array()
		for i in range(24):
			var u: float = float(i) / 23.0
			var bow: float = sin(u * PI) * (-35.0 + float(strand) * 7.0)
			var wave: float = sin(u * 13.0 - _time * 5.0 + strand * .8) * (4.0 + u * 18.0)
			points.append(start.lerp(end, u) + normal * (bow + wave) * _unit)
		_line(points, Color(Color("fff0b1") if strand % 3 == 0 else Color("b4dcfa"), opacity * .48), (3.0 + (strand % 3) * 2.0) * _unit, "add")
	for i in range(20):
		var u: float = fposmod(_time * .8 + i * .137, 1.0)
		var at: Vector2 = start.lerp(end, u) + normal * sin(_time * 3.0 + i) * (10.0 + 35.0 * u) * _unit
		_diamond(at, Vector2(2.5, 7.0) * _unit, i + _time, Color(Color("fff5c8"), opacity * sin(u * PI) * .9), false)
	for i in range(5):
		var u: float = fposmod(_time * .7 + float(i) / 5.0, 1.0)
		_broken_ring(start.lerp(end, u), (20.0 + u * 25.0) * _unit, .7, Color("c2eaff"), opacity * .55, 2.0 * _unit)
	_light(end, 130.0 * _unit, Color("d8ebff"), opacity * .25)

func _serpent_celestial_impact(point: Vector2, direction: Vector2, age: float) -> void:
	var fade: float = _fade(age, 1.3)
	if fade <= 0.0:
		return
	_light(point, (140.0 + age * 150.0) * _unit, Color("d8ecff"), fade * .4)
	for i in range(6):
		_broken_ring(point, (30.0 + age * (150.0 + i * 28.0)) * _unit, .75, Color("f8df9a") if i % 2 == 0 else Color("c3eaff"), fade * .75, (4.0 - i * .4) * _unit)
	for i in range(28):
		var ray: Vector2 = Vector2.from_angle(i * TAU / 28.0 + direction.angle())
		var at: Vector2 = point + ray * age * (90.0 + _hash(i) * 170.0) * _unit
		_diamond(at, Vector2(2.5, 8.0) * _unit * fade, ray.angle(), Color(Color("fff4bd"), fade * .85), false)

# Furnace Fault travels across the floor as sequential eruptions, not an
# instantaneous full-length ground decal. Each stone has its own sampled age.
func _serpent_fault_charge(point: Vector2, amount: float) -> void:
	_light(point, (80.0 + amount * 130.0) * _unit, Color("e9752b"), amount * .25)
	for i in range(4):
		_broken_ring(point, (24.0 + i * 18.0 + amount * 15.0) * _unit, .32, Color("df813b"), amount * .6, 2.5 * _unit)
	for i in range(12):
		var angle: float = i * TAU / 12.0
		var at: Vector2 = point + Vector2(cos(angle), sin(angle) * .25) * (50.0 + 25.0 * amount) * _unit
		_diamond(at, Vector2(2.0, 6.0) * _unit, angle, Color(Color("e7a150"), amount * .6), false)

func _serpent_fault_wave(start: Vector2, target: Vector2, release: float, contact: float) -> void:
	for i in range(14):
		var u: float = float(i) / 13.0
		var local_age: float = _time - lerpf(release, contact, u)
		if local_age < 0.0 or local_age > 1.0:
			continue
		var fade: float = _fade(local_age, 1.0)
		var at: Vector2 = start.lerp(target, u)
		_stamp("smoke", at, Vector2(65.0 + local_age * 55.0, 35.0 + local_age * 45.0) * _unit, float(i), Color(Color("543826"), fade * .36))
		_broken_ring(at, (18.0 + local_age * 65.0) * _unit, .3, Color("d36c2b"), fade * .7, 3.0 * _unit)
		# Terra-only sparks vent with each independently timed floor eruption.
		for spark in range(5):
			var drift: float = (float(spark) - 2.0) * (10.0 + local_age * 20.0)
			var ember: Vector2 = at + Vector2(drift, -local_age * (35.0 + float(spark) * 9.0)) * _unit
			_diamond(ember, Vector2(2.0, 7.0) * _unit * fade, float(spark) * .5, Color(Color("f4a24b"), fade * .8), true)
		for shard in range(4):
			var side: float = (float(shard) - 1.5) * 12.0
			var up: float = sin(clampf(local_age / .7, 0.0, 1.0) * PI) * (28.0 + shard * 9.0)
			var rock: Vector2 = at + Vector2(side, -up) * _unit
			_diamond(rock, Vector2(6.0, 13.0) * _unit * fade, float(shard) * .5, Color(Color("704632"), fade), false)
			_diamond(rock, Vector2(1.5, 7.0) * _unit * fade, float(shard) * .5, Color(Color("f29942"), fade * .75), false)

func _serpent_fault_impact(point: Vector2, age: float) -> void:
	var fade: float = _fade(age, 1.5)
	if fade <= 0.0:
		return
	_stamp("smoke", point, Vector2(160.0 + age * 200.0, 75.0 + age * 100.0) * _unit, age, Color(Color("543524"), fade * .52))
	_light(point, (150.0 + age * 150.0) * _unit, Color("ec8434"), fade * .32)
	for i in range(6):
		_broken_ring(point, (25.0 + age * (170.0 + i * 28.0)) * _unit, .35, Color("d5793a"), fade * .7, (4.0 - i * .4) * _unit)
	for i in range(26):
		var ray: Vector2 = Vector2.from_angle(i * TAU / 26.0)
		var at: Vector2 = point + ray * age * (90.0 + _hash(i) * 180.0) * _unit + Vector2(0, age * age * 40.0) * _unit
		_diamond(at, Vector2(4.0, 10.0) * _unit * fade, ray.angle(), Color(Color("ef9a48") if i % 3 == 0 else Color("704731"), fade * .9), false)

# Rift Bellower: independently authored sound-pressure rings and stone flecks.
# Absolute time makes scrubbing deterministic; this is presentation only.
func _rift_resonance(muzzle: Vector2, target: Vector2, release: float, contact: float, gene: String) -> void:
	var tint := Color("82f6e6") if gene == "Aether" else Color("d7b47b")
	if _time >= release and _time < contact:
		var u := clampf((_time - release) / maxf(0.01, contact - release), 0.0, 1.0)
		var center := muzzle.lerp(target, u)
		for i in range(3):
			var radius := (8.0 + float(i) * 6.0 + u * 8.0) * _unit
			_arc(center, radius, -PI * 0.7, PI * 0.7, tint, 0.75 - float(i) * 0.16, 1.3 * _unit, 1.0)
		_light(center, 35.0 * _unit, tint, 0.35)
	if _time >= contact and _time < contact + 0.5:
		var u := (_time - contact) / 0.5
		var fade := 1.0 - u
		for i in range(3):
			_arc(target, (9.0 + float(i) * 7.0 + u * 24.0) * _unit, 0.0, TAU, tint, fade * 0.6, 1.5 * _unit, 0.7)
		for i in range(8):
			var angle := float(i) * TAU / 8.0 + 0.2
			var at := target + Vector2.from_angle(angle) * (7.0 + u * 32.0) * _unit
			_diamond(at, Vector2(2.5, 4.0) * _unit, angle, Color(tint, fade * 0.75), true)
		_light(target, (50.0 + u * 20.0) * _unit, tint, fade * 0.4)
