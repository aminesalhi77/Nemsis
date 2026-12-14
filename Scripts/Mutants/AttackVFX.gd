extends Node2D
class_name AttackVFX
## Presentation-only textured VFX. Absolute animation time still drives every
## layer; body poses, delivery, contact and gameplay are deliberately untouched.
var actor: CombatSpriteAnimator
var target_world := Vector2.ZERO
var home_world := Vector2.ZERO
var spec: Dictionary = {}
var motion_key: String = ""
var time: float = 0.0
var effects_enabled: bool = true
var sample_count: int = 0
var commands: Array[Dictionary] = []
const ImpactStudy = preload("res://Scripts/UI/VFXElementalImpactStudy.gd")
const ImpactMapping = preload("res://Scripts/Mutants/CombatImpactMapping.gd")
const ProjectileStudy = preload("res://Scripts/UI/VFXProjectileStudy.gd")
const ProjectileMapping = preload("res://Scripts/Mutants/CombatProjectileMapping.gd")
var _composer := AttackVFXComposer.new()
var _surface: AttackVFXLayer
var _light: AttackVFXLayer
var _impact_study: Control
var _projectile_study: Control

func setup(source: CombatSpriteAnimator, target: Vector2, home: Vector2, motion: String) -> void:
	actor = source
	target_world = target
	home_world = home
	motion_key = motion
	spec = actor.rig.motions[motion]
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
	sample(0)

func sample(seconds: float) -> void:
	time = maxf(0, seconds)
	sample_count += 1
	visible = effects_enabled and is_instance_valid(actor) and is_instance_valid(actor.rig) and actor.rig.state == motion_key
	commands = []
	if visible:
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
	if _surface != null:
		_surface.set_commands(commands, "mix")
		_light.set_commands(commands, "add")

# One pooled effect per attack, sampled by the director's absolute presentation
# clock. The lab control is not allowed to advance itself during combat.
func _configure_library_impact() -> void:
	if is_instance_valid(_impact_study):
		_impact_study.queue_free()
		_impact_study = null
	if not is_instance_valid(actor) or _light == null:
		return
	var style: int = ImpactMapping.style_for(spec, actor.sheet_prefix)
	if style < 0:
		return
	_impact_study = ImpactStudy.new()
	_impact_study.name = "LibraryImpact"
	_impact_study.set("style", style)
	_impact_study.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_study.modulate = Color(1.0, 1.0, 1.0, 0.55)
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
	if not is_instance_valid(actor) or _surface == null:
		return
	var style: int = ProjectileMapping.style_for(spec, actor.sheet_prefix)
	if style < 0:
		return
	_projectile_study = ProjectileStudy.new()
	_projectile_study.name = "LibraryProjectile"
	_projectile_study.set("style", style)
	_projectile_study.set("delivery_only", true)
	_projectile_study.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_projectile_study.modulate = Color(1.0, 1.0, 1.0, 0.42)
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

func _socket(seconds: float, point: Vector2) -> Vector2:
	var local: Vector2 = actor.rig.socket_at(motion_key, seconds, str(spec["socket"]), point)
	return to_local(actor.rig.to_global(local))
