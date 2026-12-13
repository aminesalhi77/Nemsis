extends Node2D
## Short-lived, presentation-only sampled cutout echo. It never seeks the live
## animation or emits contact. Hidden/surface-only art is intentionally skipped.
const ECHO_SHADER: Shader = preload("res://Scripts/Shaders/AttackAfterimage.gdshader")
var _ghosts: Dictionary = {}

func sample(actor: CombatSpriteAnimator, motion: String, seconds: float, spec: Dictionary) -> void:
	visible = false
	for ghost in _ghosts.values():
		if is_instance_valid(ghost):
			ghost.hide()
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		return
	if str(spec.get("delivery", "")) not in ["melee", "leap"] or not spec.has("socket"):
		return
	var fps := float(spec.get("fps", 24.0))
	var frame := seconds * fps
	var impact := float(spec.get("impact", 0.0))
	if frame < impact - 3.0 or frame >= impact:
		return
	var bone := str(spec["socket"])
	if not actor.rig.bones.has(bone):
		return
	var tip := Vector2(float(spec["tip"][0]), float(spec["tip"][1]))
	var now := actor.rig.socket_at(motion, seconds, bone, tip)
	var before := actor.rig.socket_at(motion, maxf(0.0, seconds - 1.0 / fps), bone, tip)
	var displacement := now - before
	if displacement.length() < 3.0:
		return
	var world_delta := actor.rig.global_transform.basis_xform(displacement.limit_length(40.0))
	var local_delta := global_transform.affine_inverse().basis_xform(world_delta)
	var count := 0
	for key in actor.rig.art:
		var source := actor.rig.art[key] as Sprite2D
		if not is_instance_valid(source) or not source.is_visible_in_tree() or source.texture == null:
			continue
		if count >= 32:
			break
		var ghost: Sprite2D = _ghosts.get(key) as Sprite2D
		if not is_instance_valid(ghost):
			ghost = Sprite2D.new()
			var mat := ShaderMaterial.new()
			mat.shader = ECHO_SHADER
			ghost.material = mat
			add_child(ghost)
			_ghosts[key] = ghost
		ghost.texture = source.texture
		ghost.centered = source.centered
		ghost.offset = source.offset
		ghost.transform = global_transform.affine_inverse() * source.global_transform
		ghost.position -= local_delta * 0.65
		ghost.modulate = Color(0.85, 0.95, 1.0, 0.16)
		ghost.show()
		count += 1
	visible = count > 0
