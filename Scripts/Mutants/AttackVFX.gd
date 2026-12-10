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
var _composer := AttackVFXComposer.new()
var _surface: AttackVFXLayer
var _light: AttackVFXLayer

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
	if _surface != null:
		_surface.set_commands(commands, "mix")
		_light.set_commands(commands, "add")

func _socket(seconds: float, point: Vector2) -> Vector2:
	var local: Vector2 = actor.rig.socket_at(motion_key, seconds, str(spec["socket"]), point)
	return to_local(actor.rig.to_global(local))
