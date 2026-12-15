extends SceneTree
## Manual logic smoke test; no world, save writes or draw calls required.
func _initialize() -> void:
	var layer := AttackVFXLayer.new()
	var empty: Array[Dictionary] = []
	layer.set_commands(empty, "mix")
	assert(layer.commands.is_empty())
	var packet: Array[Dictionary] = [{"kind": "placeholder", "blend": "mix"}]
	layer.set_commands(packet, "mix")
	assert(layer.commands.size() == 1)
	layer.set_commands(empty, "mix")
	assert(layer.commands.is_empty())
	layer.set_commands(empty, "mix")
	assert(layer.commands.is_empty())
	layer.free()
	print("Empty VFX packet behavior passed")
	quit(0)
