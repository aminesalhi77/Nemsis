extends Node2D
class_name AttackVFX
## Presentation-only textured VFX. Absolute animation time still drives every
## layer; body poses, delivery, contact and gameplay are deliberately untouched.
var actor: CombatSpriteAnimator
var target_world := Vector2.ZERO
var target_ground_world := Vector2.ZERO
var _replacement: Dictionary = {}
var home_world := Vector2.ZERO
var spec: Dictionary = {}
var motion_key: String = ""
var time: float = 0.0
var effects_enabled: bool = true
var sample_count: int = 0
var commands: Array[Dictionary] = []
const EmberSerpentBlackSunVFX = preload("res://Scripts/Mutants/EmberSerpentBlackSunVFX.gd")
const EmberSerpentBreathVFX = preload("res://Scripts/Mutants/EmberSerpentBreathVFX.gd")
const DiverHadalGraspVFX = preload("res://Scripts/Mutants/DiverHadalGraspVFX.gd")
const GraveboundGraspVFX = preload("res://Scripts/Mutants/GraveboundGraspVFX.gd")
const KingRoyalEclipseVFX = preload("res://Scripts/Mutants/KingRoyalEclipseVFX.gd")
const KingSovereignDriveVFX = preload("res://Scripts/Mutants/KingSovereignDriveVFX.gd")
const PrismSpectrumFractureVFX = preload("res://Scripts/Mutants/PrismSpectrumFractureVFX.gd")
const TerraFaultlineSlamVFX = preload("res://Scripts/Mutants/TerraFaultlineSlamVFX.gd")
const AquaTidalSurgeVFX = preload("res://Scripts/Mutants/AquaTidalSurgeVFX.gd")
const PyroCinderCastVFX = preload("res://Scripts/Mutants/PyroCinderCastVFX.gd")
const AetherCelestialGaleVFX = preload("res://Scripts/Mutants/AetherCelestialGaleVFX.gd")
const MechaReactorBreakerVFX = preload("res://Scripts/Mutants/MechaReactorBreakerVFX.gd")
const UmbraAbyssalMawVFX = preload("res://Scripts/Mutants/UmbraAbyssalMawVFX.gd")
const GraveboundTremorVFX = preload("res://Scripts/Mutants/GraveboundTremorVFX.gd")
const SovereignAetherfallVFX = preload("res://Scripts/Mutants/SovereignAetherfallVFX.gd")
const SovereignFaultbreakerVFX = preload("res://Scripts/Mutants/SovereignFaultbreakerVFX.gd")
const SovereignVoidflameShader: Shader = preload("res://Assets/VFX/Shaders/SovereignVoidflame.gdshader")
const SovereignEnergyShader: Shader = preload("res://Assets/VFX/Shaders/SovereignCleaveEnergy.gdshader")
const SovereignChargeShader: Shader = preload("res://Assets/VFX/Shaders/SovereignCleaveCharge.gdshader")
const Replacements = preload("res://Scripts/Mutants/CombatVFXReplacements.gd")
const ImpactStudy = preload("res://Scripts/UI/VFXElementalImpactStudy.gd")
const ImpactMapping = preload("res://Scripts/Mutants/CombatImpactMapping.gd")
const ProjectileStudy = preload("res://Scripts/UI/VFXProjectileStudy.gd")
const ProjectileMapping = preload("res://Scripts/Mutants/CombatProjectileMapping.gd")
const MeleeStudy = preload("res://Scripts/UI/VFXMeleeStudy.gd")
const MeleeMapping = preload("res://Scripts/Mutants/CombatMeleeMapping.gd")
const AreaStudy = preload("res://Scripts/UI/VFXElementalAreaStudy.gd")
const AreaMapping = preload("res://Scripts/Mutants/CombatAreaMapping.gd")
var _composer := AttackVFXComposer.new()
var _surface: AttackVFXLayer
var _light: AttackVFXLayer
var _impact_study: Control
var _projectile_study: Control
var _melee_study: Control
var _area_study: Control
var _extra_studies: Dictionary = {}
var _sovereign_energy: ColorRect
var _sovereign_charge: ColorRect
var _native_sovereign_cleave: Node2D
var _is_native_sovereign_cleave := false
var _mobile_sovereign_cleave := false
var _is_native_sovereign_voidflame := false
var _native_sovereign_voidflame: RefCounted
var _is_native_serpent_black_sun := false
var _serpent_black_sun: Node2D
var _is_native_serpent_breath := false
var _serpent_breath: Node2D
var _is_native_diver_hadal := false
var _diver_hadal: Node2D
var _is_native_gravebound_grasp := false
var _is_native_king_royal_eclipse := false
var _king_royal: Node2D
var _is_native_sovereign_drive := false
var _is_native_prism_fracture := false
var _is_native_terra_faultline_slam := false
var _is_native_aqua_tidal_surge := false
var _is_native_pyro_cinder_cast := false
var _is_native_aether_celestial_gale := false
var _is_native_mecha_reactor_breaker := false
var _is_native_umbra_abyssal_maw := false
var _king_drive: Node2D
var _prism_fracture: Node2D
var _terra_fault: Node2D
var _aqua_tide: Node2D
var _pyro_bolt: Node2D
var _aether_gale_vfx: Node2D
var _mecha_breaker_vfx: Node2D
var _umbra_maw_vfx: Node2D
var _gravebound_grasp: Node2D
var _is_native_gravebound_tremor := false
var _gravebound_tremor: Node2D
var _is_native_sovereign_aetherfall := false
var _aetherfall: Node2D
var _is_native_sovereign_faultbreaker := false
var _faultbreaker: Node2D
var _voidflame_root: Node2D
var _voidflame_field: ColorRect

func setup(source: CombatSpriteAnimator, target: Vector2, home: Vector2, motion: String, target_ground: Vector2 = Vector2(INF, INF)) -> void:
	actor = source
	target_world = target
	target_ground_world = target_ground if is_finite(target_ground.x) and is_finite(target_ground.y) else target
	home_world = home
	motion_key = motion
	_replacement = Replacements.for_motion(source.sheet_prefix, motion)
	_is_native_sovereign_cleave = source.sheet_prefix == "CrystallineSovereign" and motion == "attack_prism"
	_is_native_sovereign_voidflame = source.sheet_prefix == "CrystallineSovereign" and motion == "attack_umbra"
	_is_native_serpent_black_sun = source.sheet_prefix == "EmberSerpent" and motion == "attack_umbra"
	_is_native_serpent_breath = source.sheet_prefix == "EmberSerpent" and motion == "attack_pyro"
	_is_native_diver_hadal = source.sheet_prefix == "AbyssalDiver" and motion == "attack_umbra"
	_is_native_gravebound_grasp = source.sheet_prefix == "Gravebound" and motion == "attack_umbra"
	_is_native_king_royal_eclipse = source.sheet_prefix == "SkeletonKing" and motion == "attack_umbra"
	_is_native_sovereign_drive = source.sheet_prefix == "SkeletonKing" and motion == "attack_mecha"
	_is_native_prism_fracture = source.sheet_prefix == "Prism" and motion == "attack_prism"
	_is_native_terra_faultline_slam = source.sheet_prefix == "Terra" and motion == "attack_terra"
	_is_native_aqua_tidal_surge = source.sheet_prefix == "Aqua" and motion == "attack_aqua"
	_is_native_pyro_cinder_cast = source.sheet_prefix == "Pyro" and motion == "attack_pyro"
	_is_native_aether_celestial_gale = source.sheet_prefix == "Aether" and motion == "attack_aether"
	if _is_native_gravebound_grasp:
		_replacement = {}
	_is_native_gravebound_tremor = source.sheet_prefix == "Gravebound" and motion == "attack_terra"
	_is_native_sovereign_aetherfall = source.sheet_prefix == "CrystallineSovereign" and motion == "attack_aether"
	_is_native_sovereign_faultbreaker = source.sheet_prefix == "CrystallineSovereign" and motion == "attack_terra"
	_mobile_sovereign_cleave = OS.has_feature("mobile")
	spec = actor.rig.motions[motion]
	_is_native_mecha_reactor_breaker = source.sheet_prefix == "Mecha" and motion == "attack_mecha" and str(spec.get("vfx_style", "")) == "mecha_reactor_breaker"
	_is_native_umbra_abyssal_maw = source.sheet_prefix == "Umbra" and motion == "attack_umbra" and str(spec.get("vfx_style", "")) == "umbra_abyssal_maw"
	z_index = 8
	if _surface == null:
		_surface = AttackVFXLayer.new()
		_surface.name = "SmokeAndMaterials"
		_surface.configure(false)
		add_child(_surface)
		_light = AttackVFXLayer.new()
		_light.name = "LightAndFilaments"
		_light.configure(true)
		add_child(_light)
	_configure_library_impact()
	_configure_library_projectile()
	_configure_library_melee()
	_configure_library_area()
	_configure_extra_studies()
	_configure_native_sovereign_cleave()
	_configure_native_voidflame()
	_configure_faultbreaker()
	_configure_aetherfall()
	_configure_gravebound_tremor()
	_configure_gravebound_grasp()
	_configure_diver_hadal()
	_configure_king_royal()
	_configure_king_sovereign_drive()
	_configure_prism_fracture()
	_configure_terra_faultline()
	_configure_aqua_tidal_surge()
	_configure_pyro_cinder_cast()
	_configure_aether_celestial_gale()
	_configure_mecha_reactor_breaker()
	_configure_umbra_abyssal_maw()
	_configure_serpent_breath()
	_configure_serpent_black_sun()
	sample(0)

func sample(seconds: float) -> void:
	time = maxf(0, seconds)
	sample_count += 1
	visible = effects_enabled and is_instance_valid(actor) and is_instance_valid(actor.rig) and actor.rig.state == motion_key
	commands = []
	if visible and _replacement.is_empty() and not _is_native_sovereign_voidflame and not _is_native_sovereign_faultbreaker and not _is_native_sovereign_aetherfall and not _is_native_gravebound_tremor and not _is_native_gravebound_grasp and not _is_native_diver_hadal and not _is_native_serpent_breath and not _is_native_king_royal_eclipse and not _is_native_sovereign_drive and not _is_native_serpent_black_sun and not _is_native_prism_fracture and not _is_native_terra_faultline_slam and not _is_native_aqua_tidal_surge and not _is_native_pyro_cinder_cast and not _is_native_aether_celestial_gale and not _is_native_mecha_reactor_breaker and not _is_native_umbra_abyssal_maw:
		var context: Dictionary = {
			"unit": actor.get_world_visual_height() / 124.0,
			"identity": actor.sheet_prefix,
			"target": to_local(target_world),
			"home": to_local(home_world),
			"feet": to_local(actor.global_position)
		}
		commands = _composer.compose(spec, time, context, _socket)
	_sample_library_impact(time)
	_sample_library_projectile(time)
	_sample_library_melee(time)
	_sample_library_area(time)
	_sample_extra_studies(time)
	_sample_native_sovereign_cleave(time)
	_sample_native_voidflame(time)
	_sample_faultbreaker(time)
	_sample_aetherfall(time)
	_sample_gravebound_tremor(time)
	_sample_gravebound_grasp(time)
	_sample_diver_hadal(time)
	_sample_king_royal(time)
	_sample_king_sovereign_drive(time)
	_sample_prism_fracture(time)
	_sample_terra_faultline(time)
	_sample_aqua_tidal_surge(time)
	_sample_pyro_cinder_cast(time)
	_sample_aether_celestial_gale(time)
	_sample_mecha_reactor_breaker(time)
	_sample_umbra_abyssal_maw(time)
	_sample_serpent_breath(time)
	_sample_serpent_black_sun(time)
	if visible and _is_native_prism_fracture and is_instance_valid(_prism_fracture):
		commands.append_array(_prism_fracture.call("light_commands", "impact"))
	if visible and _is_native_terra_faultline_slam and is_instance_valid(_terra_fault):
		commands.append_array(_terra_fault.call("light_commands", "impact"))
	if visible and _is_native_aqua_tidal_surge and is_instance_valid(_aqua_tide):
		commands.append_array(_aqua_tide.call("light_commands", "impact"))
	if visible and _is_native_pyro_cinder_cast and is_instance_valid(_pyro_bolt):
		commands.append_array(_pyro_bolt.call("light_commands", "impact"))
	if visible and _is_native_aether_celestial_gale and is_instance_valid(_aether_gale_vfx):
		commands.append_array(_aether_gale_vfx.call("light_commands", "impact"))
	if visible and _is_native_mecha_reactor_breaker and is_instance_valid(_mecha_breaker_vfx):
		commands.append_array(_mecha_breaker_vfx.call("light_commands", "impact"))
	if visible and _is_native_umbra_abyssal_maw and is_instance_valid(_umbra_maw_vfx):
		commands.append_array(_umbra_maw_vfx.call("light_commands", "impact"))
	if _surface != null:
		_surface.set_commands(commands, "mix")
		_light.set_commands(commands, "add")

# One pooled effect per attack, sampled by the director's absolute presentation
# clock. The lab control is not allowed to advance itself during combat.
func _configure_library_impact() -> void:
	if is_instance_valid(_impact_study):
		_impact_study.queue_free()
		_impact_study = null
	if not is_instance_valid(actor) or _light == null or _is_native_sovereign_voidflame or _is_native_sovereign_faultbreaker or _is_native_sovereign_aetherfall or _is_native_gravebound_tremor or _is_native_gravebound_grasp or _is_native_diver_hadal or _is_native_serpent_breath or _is_native_king_royal_eclipse or _is_native_sovereign_drive or _is_native_serpent_black_sun or _is_native_prism_fracture or _is_native_terra_faultline_slam or _is_native_aqua_tidal_surge or _is_native_pyro_cinder_cast or _is_native_aether_celestial_gale or _is_native_mecha_reactor_breaker or _is_native_umbra_abyssal_maw:
		return
	var style: int = int(_replacement.get("impact", -1)) if not _replacement.is_empty() else ImpactMapping.style_for(spec, actor.sheet_prefix)
	if style < 0:
		return
	_impact_study = ImpactStudy.new()
	_impact_study.name = "LibraryImpact"
	_impact_study.set("style", style)
	_impact_study.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_study.modulate = Color(1.0, 1.0, 1.0, 0.9 if not _replacement.is_empty() else 0.55)
	_impact_study.hide()
	_light.add_child(_impact_study)
	_impact_study.set_process(false)

func _sample_library_impact(seconds: float) -> void:
	if not is_instance_valid(_impact_study):
		return
	var age: float = ImpactMapping.contact_age(spec, seconds)
	var duration: float = ImpactStudy.DURATION
	var active: bool = visible and age >= 0.0 and age < duration
	_impact_study.visible = active
	if not active:
		return
	var scale_unit: float = clampf(actor.get_world_visual_height() / 124.0, 0.2, 4.0)
	var effect_size: Vector2 = Vector2.ONE * (220.0 * scale_unit)
	_impact_study.size = effect_size
	_impact_study.position = to_local(target_world) - effect_size * Vector2(0.5, 0.53)
	_impact_study.set("elapsed", age)
	_impact_study.queue_redraw()

# Delivery is reconstructed from the authored release socket and target at each
# sample. Preview windup/impact are suppressed: existing authored effects and
# the separate contact accent own those phases. This never emits combat signals.
func _configure_library_projectile() -> void:
	if is_instance_valid(_projectile_study):
		_projectile_study.queue_free()
		_projectile_study = null
	if not is_instance_valid(actor) or _surface == null or _is_native_sovereign_faultbreaker or _is_native_sovereign_aetherfall or _is_native_gravebound_tremor or _is_native_gravebound_grasp or _is_native_diver_hadal or _is_native_serpent_breath or _is_native_king_royal_eclipse or _is_native_sovereign_drive or _is_native_serpent_black_sun or _is_native_prism_fracture or _is_native_terra_faultline_slam or _is_native_aqua_tidal_surge or _is_native_pyro_cinder_cast or _is_native_aether_celestial_gale or _is_native_mecha_reactor_breaker or _is_native_umbra_abyssal_maw:
		return
	var style: int = int(_replacement.get("projectile", -1)) if not _replacement.is_empty() else ProjectileMapping.style_for(spec, actor.sheet_prefix)
	if style < 0:
		return
	_projectile_study = ProjectileStudy.new()
	_projectile_study.name = "LibraryProjectile"
	_projectile_study.set("style", style)
	_projectile_study.set("delivery_only", true)
	_projectile_study.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_projectile_study.modulate = Color(1.0, 1.0, 1.0, 0.9 if not _replacement.is_empty() else 0.42)
	_projectile_study.hide()
	_surface.add_child(_projectile_study)
	_projectile_study.set_process(false)

func _sample_library_projectile(seconds: float) -> void:
	if not is_instance_valid(_projectile_study):
		return
	var progress: float = ProjectileMapping.travel_progress(spec, seconds)
	_projectile_study.visible = visible and progress >= 0.0
	if not _projectile_study.visible:
		return
	var fps: float = float(spec["fps"])
	var tip: Array = spec["tip"]
	var muzzle: Vector2 = _socket(float(spec["release"]) / fps, Vector2(float(tip[0]), float(tip[1])))
	var direction: Vector2 = to_local(target_world) - muzzle
	var distance: float = direction.length()
	if not is_finite(distance) or distance < 1.0 or distance > 3000.0:
		_projectile_study.hide()
		return
	var unit: float = clampf(actor.get_world_visual_height() / 124.0, 0.2, 4.0)
	var canvas_size: Vector2 = Vector2(distance / 0.7, 220.0 * unit)
	var origin: Vector2 = canvas_size * Vector2(0.15, 0.53)
	_projectile_study.size = canvas_size
	_projectile_study.pivot_offset = origin
	_projectile_study.position = muzzle - origin
	_projectile_study.rotation = direction.angle()
	_projectile_study.set("elapsed", ProjectileStudy.WINDUP + progress * ProjectileStudy.TRAVEL)
	_projectile_study.queue_redraw()

# Sample only the contact and follow-through. The preview's early flashes and
# anticipation cannot precede the authored hit; the body and weapon remain the
# character's own. A single pooled child is freed with the attack director.
func _configure_library_melee() -> void:
	if is_instance_valid(_melee_study):
		_melee_study.queue_free()
		_melee_study = null
	if not is_instance_valid(actor) or _light == null or _is_native_sovereign_cleave or _is_native_sovereign_faultbreaker or _is_native_sovereign_aetherfall or _is_native_gravebound_tremor or _is_native_gravebound_grasp or _is_native_diver_hadal or _is_native_serpent_breath or _is_native_king_royal_eclipse or _is_native_sovereign_drive or _is_native_serpent_black_sun or _is_native_prism_fracture or _is_native_terra_faultline_slam or _is_native_aqua_tidal_surge or _is_native_pyro_cinder_cast or _is_native_aether_celestial_gale or _is_native_mecha_reactor_breaker or _is_native_umbra_abyssal_maw:
		return
	var style: int = int(_replacement.get("melee", -1)) if not _replacement.is_empty() else MeleeMapping.style_for(spec, actor.sheet_prefix)
	if style < 0:
		return
	_melee_study = MeleeStudy.new()
	_melee_study.name = "LibraryMelee"
	_melee_study.set("style", style)
	_melee_study.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_melee_study.modulate = Color(1.0, 1.0, 1.0, 0.85 if not _replacement.is_empty() else 0.38)
	_melee_study.hide()
	_light.add_child(_melee_study)
	_melee_study.set_process(false)

func _sample_library_melee(seconds: float) -> void:
	if not is_instance_valid(_melee_study):
		return
	var age: float = ImpactMapping.contact_age(spec, seconds)
	var style: int = int(_melee_study.get("style"))
	var contact_sample: float = MeleeStudy.WINDUP + MeleeMapping.phase_at_contact(style) * (MeleeStudy.DURATION - MeleeStudy.WINDUP)
	var study_time: float = contact_sample + age
	_melee_study.visible = visible and age >= 0.0 and study_time < MeleeStudy.DURATION
	if not _melee_study.visible:
		return
	var side: float = 220.0 * clampf(actor.get_world_visual_height() / 124.0, 0.2, 4.0)
	var anchor: Vector2 = MeleeMapping.contact_point(style, side)
	_melee_study.size = Vector2.ONE * side
	_melee_study.pivot_offset = anchor
	# A stomp originates at the attacker's feet, not the remote victim.
	var contact_world: Vector2 = actor.global_position if style == 5 else target_world
	_melee_study.position = to_local(contact_world) - anchor
	_melee_study.scale = Vector2(-1.0 if target_world.x < home_world.x else 1.0, 1.0)
	_melee_study.set("elapsed", study_time)
	_melee_study.queue_redraw()

# A local follow-through only, at the existing target and contact.
# It does not imply additional targets, hits or altered combat area.
func _configure_library_area() -> void:
	if is_instance_valid(_area_study):
		_area_study.queue_free()
		_area_study = null
	if not is_instance_valid(actor) or _light == null or _is_native_sovereign_faultbreaker or _is_native_sovereign_aetherfall or _is_native_gravebound_tremor or _is_native_gravebound_grasp or _is_native_diver_hadal or _is_native_serpent_breath or _is_native_king_royal_eclipse or _is_native_sovereign_drive or _is_native_serpent_black_sun or _is_native_prism_fracture or _is_native_terra_faultline_slam or _is_native_aqua_tidal_surge or _is_native_pyro_cinder_cast or _is_native_aether_celestial_gale or _is_native_mecha_reactor_breaker or _is_native_umbra_abyssal_maw:
		return
	var style: int = int(_replacement.get("area", -1)) if not _replacement.is_empty() else AreaMapping.style_for(spec, actor.sheet_prefix)
	if style < 0:
		return
	_area_study = AreaStudy.new()
	_area_study.name = "LibraryArea"
	_area_study.set("style", style)
	_area_study.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area_study.modulate = Color(1.0, 1.0, 1.0, 0.85 if not _replacement.is_empty() else 0.35)
	_area_study.hide()
	_light.add_child(_area_study)
	_area_study.set_process(false)

func _sample_library_area(seconds: float) -> void:
	if not is_instance_valid(_area_study):
		return
	var age: float = ImpactMapping.contact_age(spec, seconds)
	_area_study.visible = visible and age >= 0.0 and age < AreaStudy.DURATION
	if not _area_study.visible:
		return
	var side: float = 250.0 * clampf(actor.get_world_visual_height() / 124.0, 0.2, 4.0)
	var unit: float = side / 500.0
	# Ground studies align their illustrated floor with the target's ground;
	# body-centered studies remain centered on the existing aim point.
	var area_style: int = int(_area_study.get("style"))
	var baseline: float = 0.5 if area_style in [0, 2, 3, 7, 9] else (0.48 if area_style == 4 else 0.0)
	var anchor: Vector2 = Vector2(side * 0.5, side * 0.52 + baseline * 180.0 * unit)
	_area_study.size = Vector2.ONE * side
	_area_study.pivot_offset = anchor
	var area_target: Vector2 = target_ground_world if not _replacement.is_empty() and area_style in [2, 3, 7] else target_world
	_area_study.position = to_local(area_target) - anchor
	_area_study.scale = Vector2(-1.0 if target_world.x < home_world.x else 1.0, 1.0)
	_area_study.set("elapsed", age)
	_area_study.queue_redraw()

func _socket(seconds: float, point: Vector2) -> Vector2:
	var local: Vector2 = actor.rig.socket_at(motion_key, seconds, str(spec["socket"]), point)
	return to_local(actor.rig.to_global(local))

# The native effect owns crisp geometry and motion; bounded GPU shader layers
# render flowing light. All layers share the authored contact clock.
func _configure_native_sovereign_cleave() -> void:
	if is_instance_valid(_native_sovereign_cleave):
		_native_sovereign_cleave.queue_free()
		_native_sovereign_cleave = null
	if is_instance_valid(_sovereign_energy):
		_sovereign_energy.queue_free()
		_sovereign_energy = null
	if is_instance_valid(_sovereign_charge):
		_sovereign_charge.queue_free()
		_sovereign_charge = null
	if not _is_native_sovereign_cleave:
		return
	if not ClassDB.class_exists("NemsisSovereignCleave") or not ClassDB.can_instantiate("NemsisSovereignCleave") or not ClassDB.class_has_method("NemsisSovereignCleave", "get_phase_values"):
		push_error("Sovereign's Cleave requires the updated native library. Rebuild and restart Godot.")
		return
	_native_sovereign_cleave = ClassDB.instantiate("NemsisSovereignCleave") as Node2D
	if not _native_sovereign_cleave:
		push_error("Could not initialize native Sovereign's Cleave.")
		return
	_sovereign_energy = _make_sovereign_shader_layer("SovereignEnergy", SovereignEnergyShader, _light)
	_sovereign_charge = _make_sovereign_shader_layer("SovereignCharge", SovereignChargeShader, _light)
	_native_sovereign_cleave.name = "NativeSovereignCleave"
	_native_sovereign_cleave.use_parent_material = true
	_native_sovereign_cleave.hide()
	_light.add_child(_native_sovereign_cleave)

func _make_sovereign_shader_layer(layer_name: String, shader: Shader, parent: Node) -> ColorRect:
	var layer := ColorRect.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var effect_material := ShaderMaterial.new()
	effect_material.shader = shader
	layer.material = effect_material
	layer.hide()
	parent.add_child(layer)
	return layer

func _sample_native_sovereign_cleave(seconds: float) -> void:
	if not is_instance_valid(_native_sovereign_cleave):
		return
	var age: float = ImpactMapping.contact_age(spec, seconds)
	var active: bool = visible and is_finite(age) and age >= -0.75 and age <= 0.85
	_native_sovereign_cleave.visible = active
	if is_instance_valid(_sovereign_energy):
		_sovereign_energy.visible = false
	if is_instance_valid(_sovereign_charge):
		_sovereign_charge.visible = false
	if not active:
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		return
	var sword: Vector2 = _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	var unit: float = clampf(actor.get_world_visual_height() / 124.0, 0.2, 4.0)
	var facing: float = -1.0 if target_world.x < home_world.x else 1.0
	var target_local: Vector2 = to_local(target_world)
	_native_sovereign_cleave.call("sample", age, sword, target_local, unit, facing)
	var phases: Variant = _native_sovereign_cleave.call("get_phase_values")
	if not phases is PackedFloat32Array or phases.size() != 6:
		return
	for value: float in phases:
		if not is_finite(value):
			return
	if is_instance_valid(_sovereign_charge) and phases[0] > 0.001:
		var side: float = 144.0 * unit
		_sovereign_charge.size = Vector2.ONE * side
		_sovereign_charge.position = sword - _sovereign_charge.size * 0.5
		var charge_mat := _sovereign_charge.material as ShaderMaterial
		charge_mat.set_shader_parameter("attack_age", age)
		charge_mat.set_shader_parameter("charge", clampf(phases[0], 0.0, 1.0))
		_sovereign_charge.visible = true
	if is_instance_valid(_sovereign_energy) and (phases[2] > 0.001 or phases[3] > 0.001 or phases[4] > 0.001 or (age >= 0.0 and phases[5] > 0.001)):
		var side: float = (440.0 if _mobile_sovereign_cleave else 520.0) * unit
		_sovereign_energy.size = Vector2.ONE * side
		_sovereign_energy.position = target_local - _sovereign_energy.size * 0.5
		var mat := _sovereign_energy.material as ShaderMaterial
		mat.set_shader_parameter("attack_age", age)
		mat.set_shader_parameter("facing", facing)
		mat.set_shader_parameter("detail_level", 0.0 if _mobile_sovereign_cleave else 1.0)
		mat.set_shader_parameter("sweep_progress", clampf(phases[1], 0.0, 1.0))
		mat.set_shader_parameter("sweep_opacity", clampf(phases[2], 0.0, 1.0))
		mat.set_shader_parameter("impact", clampf(phases[3], 0.0, 1.0))
		mat.set_shader_parameter("fracture", clampf(phases[4], 0.0, 1.0))
		mat.set_shader_parameter("shards", clampf(phases[5], 0.0, 1.0) if age >= 0.0 else 0.0)
		_sovereign_energy.visible = true

# Black Sun charges at the moving jaw, then uses the fixed release socket.
func _configure_serpent_black_sun() -> void:
	if is_instance_valid(_serpent_black_sun):
		_serpent_black_sun.queue_free()
		_serpent_black_sun = null
	if not _is_native_serpent_black_sun:
		return
	_serpent_black_sun = EmberSerpentBlackSunVFX.new()
	_serpent_black_sun.name = "EmberSerpentBlackSun"
	_surface.add_child(_serpent_black_sun)
	_serpent_black_sun.call("initialize")

func _sample_serpent_black_sun(seconds: float) -> void:
	if not is_instance_valid(_serpent_black_sun):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_serpent_black_sun.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	var fps := float(spec.get("fps", 0.0))
	if tip.size() < 2 or not is_finite(fps) or fps <= 0.0:
		_serpent_black_sun.hide()
		return
	var point := Vector2(float(tip[0]), float(tip[1]))
	var moving_mouth := _socket(seconds, point)
	var release_mouth := _socket(float(spec.get("release", 0.0)) / fps, point)
	_serpent_black_sun.call("sample", seconds, spec, moving_mouth, release_mouth, to_local(target_world), actor.get_world_visual_height() / 124.0, visible)

# Breath uses Ember Serpent's sampled continuous-surface jaw socket.
func _configure_serpent_breath() -> void:
	if is_instance_valid(_serpent_breath):
		_serpent_breath.queue_free()
		_serpent_breath = null
	if not _is_native_serpent_breath:
		return
	_serpent_breath = EmberSerpentBreathVFX.new()
	_serpent_breath.name = "EmberSerpentBreath"
	_surface.add_child(_serpent_breath)
	_serpent_breath.call("initialize")

func _sample_serpent_breath(seconds: float) -> void:
	if not is_instance_valid(_serpent_breath):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_serpent_breath.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_serpent_breath.hide()
		return
	var jaw_tip := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_serpent_breath.call("sample", seconds, spec, jaw_tip, to_local(target_world), actor.get_world_visual_height() / 124.0, visible)

# Hadal Grasp follows the animated claw and actual ranged target.
func _configure_diver_hadal() -> void:
	if is_instance_valid(_diver_hadal):
		_diver_hadal.queue_free()
		_diver_hadal = null
	if not _is_native_diver_hadal:
		return
	_diver_hadal = DiverHadalGraspVFX.new()
	_diver_hadal.name = "DiverHadalGrasp"
	_surface.add_child(_diver_hadal)
	_diver_hadal.call("initialize")

func _sample_diver_hadal(seconds: float) -> void:
	if not is_instance_valid(_diver_hadal):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_diver_hadal.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_diver_hadal.hide()
		return
	var claw_tip := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_diver_hadal.call("sample", seconds, spec, claw_tip, to_local(target_world), actor.get_world_visual_height() / 124.0, visible)

# Gravebound Grasp has its own presentation; preserve the former mapping as a backup.
func _configure_gravebound_grasp() -> void:
	if is_instance_valid(_gravebound_grasp):
		_gravebound_grasp.queue_free()
		_gravebound_grasp = null
	if not _is_native_gravebound_grasp:
		return
	_gravebound_grasp = GraveboundGraspVFX.new()
	_gravebound_grasp.name = "GraveboundGrasp"
	_surface.add_child(_gravebound_grasp)
	_gravebound_grasp.call("initialize")

func _sample_gravebound_grasp(seconds: float) -> void:
	if not is_instance_valid(_gravebound_grasp):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_gravebound_grasp.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_gravebound_grasp.hide()
		return
	var claw_tip := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_gravebound_grasp.call("sample", seconds, spec, claw_tip, to_local(target_world), actor.get_world_visual_height() / 124.0, visible)

# Gravebound owns a distinct ground-wave implementation and timing sampler.
func _configure_gravebound_tremor() -> void:
	if is_instance_valid(_gravebound_tremor):
		_gravebound_tremor.queue_free()
		_gravebound_tremor = null
	if not _is_native_gravebound_tremor:
		return
	_gravebound_tremor = GraveboundTremorVFX.new()
	_gravebound_tremor.name = "GraveboundTremor"
	_surface.add_child(_gravebound_tremor)
	_gravebound_tremor.call("initialize")

func _sample_gravebound_tremor(seconds: float) -> void:
	if not is_instance_valid(_gravebound_tremor):
		return
	if not is_instance_valid(actor):
		_gravebound_tremor.hide()
		return
	_gravebound_tremor.call("sample", seconds, spec, to_local(home_world), to_local(target_ground_world), actor.get_world_visual_height() / 124.0, visible)

# Dedicated Aetherfall VFX receives real moving sword and ground anchors.
func _configure_aetherfall() -> void:
	if is_instance_valid(_aetherfall):
		_aetherfall.queue_free()
		_aetherfall = null
	if not _is_native_sovereign_aetherfall:
		return
	_aetherfall = SovereignAetherfallVFX.new()
	_aetherfall.name = "SovereignAetherfall"
	_surface.add_child(_aetherfall)
	_aetherfall.call("initialize")

func _sample_aetherfall(seconds: float) -> void:
	if not is_instance_valid(_aetherfall):
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_aetherfall.hide()
		return
	var sword_tip := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_aetherfall.call("sample", seconds, spec, to_local(home_world), to_local(target_ground_world), sword_tip, actor.get_world_visual_height() / 124.0, visible)

# Faultbreaker is isolated in its own per-attack implementation; this adapter
# only supplies the existing absolute clock, authored sword socket and ground anchors.
func _configure_faultbreaker() -> void:
	if is_instance_valid(_faultbreaker):
		_faultbreaker.queue_free()
		_faultbreaker = null
	if not _is_native_sovereign_faultbreaker:
		return
	_faultbreaker = SovereignFaultbreakerVFX.new()
	_faultbreaker.name = "SovereignFaultbreaker"
	_surface.add_child(_faultbreaker)
	_faultbreaker.call("initialize")

func _sample_faultbreaker(seconds: float) -> void:
	if not is_instance_valid(_faultbreaker):
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_faultbreaker.hide()
		return
	var sword_tip := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_faultbreaker.call("sample", seconds, spec, to_local(home_world), to_local(target_ground_world), sword_tip, actor.get_world_visual_height() / 124.0, visible)

# Sovereign's original ranged motion owns the clock and the mouth socket. The
# native phase sampler and a single bounded GPU pass never touch combat signals.
func _configure_native_voidflame() -> void:
	if is_instance_valid(_voidflame_root):
		_voidflame_root.queue_free()
		_voidflame_root = null
	_voidflame_field = null
	_native_sovereign_voidflame = null
	if not _is_native_sovereign_voidflame:
		return
	if not ClassDB.class_exists("NemsisSovereignVoidflame") or not ClassDB.can_instantiate("NemsisSovereignVoidflame") or not ClassDB.class_has_method("NemsisSovereignVoidflame", "sample"):
		push_error("Voidflame Breath requires the updated native library. Rebuild and restart Godot.")
		return
	_native_sovereign_voidflame = ClassDB.instantiate("NemsisSovereignVoidflame") as RefCounted
	if not _native_sovereign_voidflame:
		push_error("Could not initialize native Voidflame Breath.")
		return
	_voidflame_root = Node2D.new()
	_voidflame_root.name = "NativeSovereignVoidflame"
	_voidflame_root.hide()
	_surface.add_child(_voidflame_root)
	_voidflame_field = _make_sovereign_shader_layer("VoidflameField", SovereignVoidflameShader, _voidflame_root)

func _sample_native_voidflame(seconds: float) -> void:
	if not is_instance_valid(_voidflame_root) or not is_instance_valid(_voidflame_field) or not is_instance_valid(_native_sovereign_voidflame):
		return
	_voidflame_root.hide()
	_voidflame_field.hide()
	if not visible:
		return
	var fps: float = float(spec.get("fps", 0.0))
	var release: float = float(spec.get("release", -1.0))
	var impact: float = float(spec.get("impact", -1.0))
	var sustain: float = float(spec.get("sustain_end", impact))
	if not is_finite(fps) or fps <= 0.0:
		return
	var phases: Variant = _native_sovereign_voidflame.call("sample", seconds * fps, release, impact, sustain)
	if not phases is PackedFloat32Array or phases.size() != 5:
		return
	for value: float in phases:
		if not is_finite(value):
			return
	if phases[0] <= 0.001 and phases[2] <= 0.001 and phases[3] <= 0.001 and phases[4] <= 0.001:
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		return
	var muzzle: Vector2 = _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	var target: Vector2 = to_local(target_world)
	var delta: Vector2 = target - muzzle
	var distance: float = delta.length()
	if not is_finite(distance) or distance < 1.0 or distance > 3000.0:
		return
	var unit: float = clampf(actor.get_world_visual_height() / 124.0, 0.2, 4.0)
	var padding: float = 84.0 * unit
	var height: float = (205.0 if _mobile_sovereign_cleave else 240.0) * unit
	var width: float = distance + padding * 2.0
	_voidflame_root.position = muzzle
	_voidflame_root.rotation = delta.angle()
	_voidflame_field.position = Vector2(-padding, -height * 0.5)
	_voidflame_field.size = Vector2(width, height)
	var mat := _voidflame_field.material as ShaderMaterial
	mat.set_shader_parameter("elapsed", seconds)
	mat.set_shader_parameter("source_u", padding / width)
	mat.set_shader_parameter("target_u", (padding + distance) / width)
	mat.set_shader_parameter("aspect_ratio", width / height)
	mat.set_shader_parameter("charge", clampf(phases[0], 0.0, 1.0))
	mat.set_shader_parameter("reach", clampf(phases[1], 0.0, 1.0))
	mat.set_shader_parameter("stream", clampf(phases[2], 0.0, 1.0))
	mat.set_shader_parameter("contact", clampf(phases[3], 0.0, 1.0))
	mat.set_shader_parameter("embers", clampf(phases[4], 0.0, 1.0))
	mat.set_shader_parameter("detail_level", 0.0 if _mobile_sovereign_cleave else 1.0)
	_voidflame_root.show()
	_voidflame_field.show()

# Additional visual phases reuse the native-sampled library studies, without
# touching the original replacement or the combat signal. They live only for
# the director's lifetime and are sampled by the same absolute attack clock.
func _configure_extra_studies() -> void:
	for child: Control in _extra_studies.values():
		if is_instance_valid(child):
			child.queue_free()
	_extra_studies.clear()
	for kind: String in ["projectile", "impact", "melee", "area"]:
		var key: String = "extra_" + kind
		if _is_native_sovereign_cleave and kind == "melee":
			continue
		if not _replacement.has(key):
			continue
		var child: Control
		match kind:
			"projectile":
				child = ProjectileStudy.new()
				child.set("delivery_only", true)
			"impact": child = ImpactStudy.new()
			"melee": child = MeleeStudy.new()
			"area": child = AreaStudy.new()
		child.name = "LibraryExtra" + kind.capitalize()
		child.set("style", int(_replacement[key]))
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		child.modulate.a = 0.45
		child.hide()
		(_surface if kind == "projectile" else _light).add_child(child)
		child.set_process(false)
		_extra_studies[kind] = child

func _sample_extra_studies(seconds: float) -> void:
	if not is_instance_valid(actor):
		return
	var scale_unit: float = clampf(actor.get_world_visual_height() / 124.0, 0.2, 4.0)
	var age: float = ImpactMapping.contact_age(spec, seconds)
	for kind: String in _extra_studies:
		var child: Control = _extra_studies[kind] as Control
		if not is_instance_valid(child):
			continue
		child.visible = false
		if not visible:
			continue
		if kind == "projectile":
			var progress: float = ProjectileMapping.travel_progress(spec, seconds)
			if progress < 0.0:
				continue
			var fps: float = float(spec["fps"])
			var tip: Array = spec["tip"]
			var muzzle: Vector2 = _socket(float(spec["release"]) / fps, Vector2(float(tip[0]), float(tip[1])))
			var direction: Vector2 = to_local(target_world) - muzzle
			var distance: float = direction.length()
			if not is_finite(distance) or distance < 1.0 or distance > 3000.0:
				continue
			var canvas_size: Vector2 = Vector2(distance / 0.7, 220.0 * scale_unit)
			var origin: Vector2 = canvas_size * Vector2(0.15, 0.53)
			child.size = canvas_size
			child.pivot_offset = origin
			child.position = muzzle - origin
			child.rotation = direction.angle()
			child.set("elapsed", ProjectileStudy.WINDUP + progress * ProjectileStudy.TRAVEL)
		elif kind == "impact":
			# Slightly delayed so the new ice/claw stays the primary contact.
			var delayed: float = age - 0.07
			if delayed < 0.0 or delayed >= ImpactStudy.DURATION:
				continue
			child.size = Vector2.ONE * (220.0 * scale_unit)
			child.position = to_local(target_world) - child.size * Vector2(0.5, 0.53)
			child.set("elapsed", delayed)
		elif kind == "melee":
			var delayed: float = age - 0.10
			var style: int = int(child.get("style"))
			var study_time: float = MeleeStudy.WINDUP + MeleeMapping.phase_at_contact(style) * (MeleeStudy.DURATION - MeleeStudy.WINDUP) + delayed
			if delayed < 0.0 or study_time >= MeleeStudy.DURATION:
				continue
			var side: float = 220.0 * scale_unit
			var anchor: Vector2 = MeleeMapping.contact_point(style, side)
			child.size = Vector2.ONE * side
			child.pivot_offset = anchor
			child.position = to_local(target_world) - anchor
			child.scale = Vector2(-1.0 if target_world.x < home_world.x else 1.0, 1.0)
			child.set("elapsed", study_time)
		else:
			var delayed: float = age - 0.12
			if delayed < 0.0 or delayed >= AreaStudy.DURATION:
				continue
			var side: float = 250.0 * scale_unit
			var anchor := Vector2(side * 0.5, side * 0.52 + 0.4 * 180.0 * side / 500.0)
			child.size = Vector2.ONE * side
			child.pivot_offset = anchor
			child.position = to_local(target_ground_world) - anchor
			child.scale = Vector2(-1.0 if target_world.x < home_world.x else 1.0, 1.0)
			child.set("elapsed", delayed)
		child.visible = true
		child.queue_redraw()

# Royal Eclipse: a dedicated native stream, seal and shard field for this exact
# Skeleton King attack. The staff tip is the origin; the torso target is the end.
func _configure_king_royal() -> void:
	if is_instance_valid(_king_royal):
		_king_royal.queue_free()
		_king_royal = null
	if not _is_native_king_royal_eclipse:
		return
	_king_royal = KingRoyalEclipseVFX.new()
	_king_royal.name = "KingRoyalEclipse"
	_surface.add_child(_king_royal)
	_king_royal.call("initialize")

func _sample_king_royal(seconds: float) -> void:
	if not is_instance_valid(_king_royal):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_king_royal.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_king_royal.hide()
		return
	var staff_tip := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_king_royal.call("sample", seconds, spec, staff_tip, to_local(target_world), to_local(actor.global_position), actor.get_world_visual_height() / 124.0, visible)

# Sovereign Drive (PL2): a dedicated native lance, sparks, embers, dust and
# launch ring for this exact Skeleton King melee. Contact stays on the authored frame.
func _configure_king_sovereign_drive() -> void:
	if is_instance_valid(_king_drive):
		_king_drive.queue_free()
		_king_drive = null
	if not _is_native_sovereign_drive:
		return
	_king_drive = KingSovereignDriveVFX.new()
	_king_drive.name = "KingSovereignDrive"
	_surface.add_child(_king_drive)
	if not bool(_king_drive.call("initialize")):
		_king_drive.queue_free()
		_king_drive = null

func _sample_king_sovereign_drive(seconds: float) -> void:
	if not is_instance_valid(_king_drive):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_king_drive.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_king_drive.hide()
		return
	var staff_tip := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_king_drive.call("sample", seconds, spec, staff_tip, to_local(target_world), to_local(actor.global_position), to_local(home_world), actor.get_world_visual_height() / 124.0, visible)

# Spectrum Fracture (PL3): a dedicated native beam, crystal, dispersion bands,
# burst, rings and colored light for this Prism attack only. Contact stays on the
# authored frame; the native samplers only draw.
func _configure_prism_fracture() -> void:
	if is_instance_valid(_prism_fracture):
		_prism_fracture.queue_free()
		_prism_fracture = null
	if not _is_native_prism_fracture:
		return
	_prism_fracture = PrismSpectrumFractureVFX.new()
	_prism_fracture.name = "PrismSpectrumFracture"
	_surface.add_child(_prism_fracture)
	if not bool(_prism_fracture.call("initialize")):
		_prism_fracture.queue_free()
		_prism_fracture = null

func _sample_prism_fracture(seconds: float) -> void:
	if not is_instance_valid(_prism_fracture):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_prism_fracture.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_prism_fracture.hide()
		return
	var socket_point := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_prism_fracture.call("sample", seconds, spec, socket_point, to_local(target_world), to_local(actor.global_position), actor.get_world_visual_height() / 124.0, visible)

# Tidal Surge (PL5): an orb charge, then a torrent that travels from the orb to the
# target, with foam, droplets, floor ripples and a contact splash. Native-only.
# The surge space starts at the orb socket; the floor sits under the feet.
func _configure_aqua_tidal_surge() -> void:
	if is_instance_valid(_aqua_tide):
		_aqua_tide.queue_free()
		_aqua_tide = null
	if not _is_native_aqua_tidal_surge:
		return
	_aqua_tide = AquaTidalSurgeVFX.new()
	_aqua_tide.name = "AquaTidalSurge"
	_surface.add_child(_aqua_tide)
	if not bool(_aqua_tide.call("initialize")):
		_aqua_tide.queue_free()
		_aqua_tide = null

func _sample_aqua_tidal_surge(seconds: float) -> void:
	if not is_instance_valid(_aqua_tide):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_aqua_tide.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_aqua_tide.hide()
		return
	var socket_point := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_aqua_tide.call("sample", seconds, spec, socket_point, to_local(target_world), to_local(actor.global_position), actor.get_world_visual_height() / 124.0, visible)

# Cinder Cast (PL6): an orb coil, then a cinder bolt that flies from the orb to the target,
# with trail wisps, embers, smoke, floor rings, a scorch and contact sparks. Native-only.
# Bolt space starts at the orb socket; the floor sits under the feet.
func _configure_pyro_cinder_cast() -> void:
	if is_instance_valid(_pyro_bolt):
		_pyro_bolt.queue_free()
		_pyro_bolt = null
	if not _is_native_pyro_cinder_cast:
		return
	_pyro_bolt = PyroCinderCastVFX.new()
	_pyro_bolt.name = "PyroCinderCast"
	_surface.add_child(_pyro_bolt)
	if not bool(_pyro_bolt.call("initialize")):
		_pyro_bolt.queue_free()
		_pyro_bolt = null

func _sample_pyro_cinder_cast(seconds: float) -> void:
	if not is_instance_valid(_pyro_bolt):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_pyro_bolt.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_pyro_bolt.hide()
		return
	var socket_point := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_pyro_bolt.call("sample", seconds, spec, socket_point, to_local(target_world), to_local(actor.global_position), actor.get_world_visual_height() / 124.0, visible)

# Celestial Gale (PL7): a torso charge, then a pale wind gale that sweeps from the chest to
# the target, with ribbons, stars, filaments, a floor halo, impact arcs and a contact burst.
# Native-only. Gale space starts at the torso socket; the floor sits under the feet.
func _configure_aether_celestial_gale() -> void:
	if is_instance_valid(_aether_gale_vfx):
		_aether_gale_vfx.queue_free()
		_aether_gale_vfx = null
	if not _is_native_aether_celestial_gale:
		return
	_aether_gale_vfx = AetherCelestialGaleVFX.new()
	_aether_gale_vfx.name = "AetherCelestialGale"
	_surface.add_child(_aether_gale_vfx)
	if not bool(_aether_gale_vfx.call("initialize")):
		_aether_gale_vfx.queue_free()
		_aether_gale_vfx = null

func _sample_aether_celestial_gale(seconds: float) -> void:
	if not is_instance_valid(_aether_gale_vfx):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_aether_gale_vfx.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_aether_gale_vfx.hide()
		return
	var socket_point := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_aether_gale_vfx.call("sample", seconds, spec, socket_point, to_local(target_world), to_local(actor.global_position), actor.get_world_visual_height() / 124.0, visible)

# Reactor Breaker (PL8): a fist charge with crawling lightning, a launch ring and fist
# trail from travel start, then a contact shock with rings, diamonds, arcs and sparks.
# Native-only, gated on Mecha + attack_mecha + mecha_reactor_breaker. Fist space starts at the fist socket.
func _configure_mecha_reactor_breaker() -> void:
	if is_instance_valid(_mecha_breaker_vfx):
		_mecha_breaker_vfx.queue_free()
		_mecha_breaker_vfx = null
	if not _is_native_mecha_reactor_breaker:
		return
	_mecha_breaker_vfx = MechaReactorBreakerVFX.new()
	_mecha_breaker_vfx.name = "MechaReactorBreaker"
	_surface.add_child(_mecha_breaker_vfx)
	if not bool(_mecha_breaker_vfx.call("initialize")):
		_mecha_breaker_vfx.queue_free()
		_mecha_breaker_vfx = null

func _sample_mecha_reactor_breaker(seconds: float) -> void:
	if not is_instance_valid(_mecha_breaker_vfx):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_mecha_breaker_vfx.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_mecha_breaker_vfx.hide()
		return
	var socket_point := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_mecha_breaker_vfx.call("sample", seconds, spec, socket_point, to_local(target_world), to_local(home_world), actor.get_world_visual_height() / 124.0, visible)

# Abyssal Maw (PL9): a violet charge at the mouth, a release floor under the feet, and a dark
# surge with jaw arcs that runs to the target, then contact arcs and rays. Native-only, gated on
# Umbra + attack_umbra + umbra_abyssal_maw. Mouth space starts at the torso socket.
func _configure_umbra_abyssal_maw() -> void:
	if is_instance_valid(_umbra_maw_vfx):
		_umbra_maw_vfx.queue_free()
		_umbra_maw_vfx = null
	if not _is_native_umbra_abyssal_maw:
		return
	_umbra_maw_vfx = UmbraAbyssalMawVFX.new()
	_umbra_maw_vfx.name = "UmbraAbyssalMaw"
	_surface.add_child(_umbra_maw_vfx)
	if not bool(_umbra_maw_vfx.call("initialize")):
		_umbra_maw_vfx.queue_free()
		_umbra_maw_vfx = null

func _sample_umbra_abyssal_maw(seconds: float) -> void:
	if not is_instance_valid(_umbra_maw_vfx):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_umbra_maw_vfx.hide()
		return
	var tip: Array = spec.get("tip", [0.0, 0.0])
	if tip.size() < 2:
		_umbra_maw_vfx.hide()
		return
	var socket_point := _socket(seconds, Vector2(float(tip[0]), float(tip[1])))
	_umbra_maw_vfx.call("sample", seconds, spec, socket_point, to_local(target_world), to_local(actor.global_position), actor.get_world_visual_height() / 124.0, visible)

# Faultline Slam (PL4): a ground wave from the Terra's home point, with cracks,
# stone teeth, rock chunks, dust, a contact shock and warm light. Native-only.
func _configure_terra_faultline() -> void:
	if is_instance_valid(_terra_fault):
		_terra_fault.queue_free()
		_terra_fault = null
	if not _is_native_terra_faultline_slam:
		return
	_terra_fault = TerraFaultlineSlamVFX.new()
	_terra_fault.name = "TerraFaultlineSlam"
	_surface.add_child(_terra_fault)
	if not bool(_terra_fault.call("initialize")):
		_terra_fault.queue_free()
		_terra_fault = null

func _sample_terra_faultline(seconds: float) -> void:
	if not is_instance_valid(_terra_fault):
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		_terra_fault.hide()
		return
	_terra_fault.call("sample", seconds, spec, to_local(home_world), to_local(target_world), actor.get_world_visual_height() / 124.0, visible)
