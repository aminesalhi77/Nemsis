extends Node2D
## Stand-only scene reuses the same rig and clips as combat and the studio.
var rig: MutantRig

func _ready() -> void:
	rig = MutantRig.new()
	add_child(rig)
	if not rig.build("res://Assets/Mutants/RiftBellower/RiftBellower_Rig.json", "res://Assets/Mutants/RiftBellower/RiftBellower_Motion.json"):
		push_error("Rift Bellower stand rig could not be built")
		return
	# This simple prototype is drawn from the upper-left of its viewport.
	rig.position = Vector2(704, 768)

func _process(delta: float) -> void:
	if is_instance_valid(rig):
		rig.advance(delta)
