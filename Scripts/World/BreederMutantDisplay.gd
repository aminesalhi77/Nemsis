extends Node2D
## Two-parent visual renderer. Existing mutant idle rigs are reused; the station
## supplies snapshots and clears on cancel/claim. Pad geometry is provisional.
const Visuals = preload("res://Scripts/Mutants/MutantVisuals.gd")
const RigScript = preload("res://Scripts/Mutants/MutantRig.gd")
const PADS := {
	1: [Vector2(500, 310), Vector2(900, 430)],
	2: [Vector2(490, 405), Vector2(922, 405)],
	3: [Vector2(426, 407), Vector2(979, 407)],
}
var _rigs: Array = []
@onready var _building: Building = get_parent() as Building
@onready var _sprite: Sprite2D = _building.get_node_or_null("Sprite2D") as Sprite2D if _building else null

## A malformed/unknown mutant is skipped, never substituted with another.
func set_parent_snapshots(parents: Array) -> void:
	for rig in _rigs:
		if is_instance_valid(rig):
			rig.queue_free()
	_rigs.clear()
	if parents.size() != 2 or not parents[0] is Dictionary or not parents[1] is Dictionary:
		return
	var first: String = str(parents[0].get("uid", ""))
	var second: String = str(parents[1].get("uid", ""))
	if not first.is_empty() and first == second:
		return
	for index in range(2):
		if str(parents[index].get("uid", "")).is_empty():
			continue
		var data: Dictionary = parents[index]
		var id: String = str(data.get("template_id", data.get("id", "")))
		var prefix: String = Visuals.resolve(id, str(data.get("sheet_prefix", "")), str(data.get("name", "")))
		if prefix == "Unrigged":
			continue
		var art: Dictionary = Visuals.definition(prefix)
		var rig: Variant = RigScript.new()
		rig.auto_flex = prefix == "RiftBellower"
		add_child(rig)
		if not rig.build(str(art.get("rig", "")), str(art.get("motion", ""))):
			rig.queue_free()
			continue
		rig.set_meta("breeder_slot", index)
		rig.play("idle", true, 0.0)
		_rigs.append(rig)
	_position_rigs()

func _process(delta: float) -> void:
	visible = _building != null and not _building.is_ghost
	if not visible or not is_visible_in_tree():
		return
	_position_rigs()
	for rig in _rigs:
		if is_instance_valid(rig):
			rig.advance(delta)

func _position_rigs() -> void:
	if not _sprite or not _sprite.texture or not _building or not PADS.has(_building.current_level):
		return
	var pads: Array = PADS[_building.current_level]
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	for rig in _rigs:
		if not is_instance_valid(rig):
			continue
		var slot: int = int(rig.get_meta("breeder_slot", 0))
		var pixel: Vector2 = origin + pads[clampi(slot, 0, 1)]
		rig.position = Vector2(pixel.x * mirrored * _sprite.scale.x, pixel.y * _sprite.scale.y)
		var master: Vector2 = rig.master_size
		var width: float = 235.0 * _sprite.scale.x
		var height: float = 220.0 * _sprite.scale.y
		var factor: float = minf(width / maxf(master.x, 1.0), height / maxf(master.y, 1.0))
		rig.scale = Vector2.ONE * maxf(0.001, factor)
