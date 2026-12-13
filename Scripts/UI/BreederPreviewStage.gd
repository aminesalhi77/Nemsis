extends Control
## Presentation-only: use the same existing idle rigs as the world station.
## Pad alignment is approximate and requires PC review at each station level.
const Visuals = preload("res://Scripts/Mutants/MutantVisuals.gd")
const RigScript = preload("res://Scripts/Mutants/MutantRig.gd")
const PADS := {
	1: [Vector2(500, 310), Vector2(900, 430)],
	2: [Vector2(490, 405), Vector2(922, 405)],
	3: [Vector2(426, 407), Vector2(979, 407)],
}
var _art: Texture2D
var _level := 1
var _rigs: Array = []
var _keys: Array = []
var _pad_fx: Variant
var _working := false

func set_pad_fx(node: Control) -> void:
	_pad_fx = node
	if _pad_fx:
		_pad_fx.configure(_art, _level)
		_update_pad_fx()

func set_job_active(active: bool) -> void:
	if _working == active:
		return
	_working = active
	_update_pad_fx()

func _update_pad_fx() -> void:
	if not is_instance_valid(_pad_fx):
		return
	var presence: Array = [false, false]
	if _keys.size() == 2:
		for i in range(2):
			presence[i] = not str(_keys[i][0]).is_empty()
	_pad_fx.set_indicators(presence, _working)

func set_art(texture: Texture2D, level: int) -> void:
	_art = texture
	_level = clampi(level, 1, 3)
	if is_instance_valid(_pad_fx):
		_pad_fx.configure(texture, _level)
	_position_rigs()

func set_parents(parents: Array) -> void:
	if parents.size() != 2:
		return
	var keys: Array = []
	for value in parents:
		var mutant: Dictionary = value if value is Dictionary else {}
		var id: String = str(mutant.get("template_id", mutant.get("id", "")))
		keys.append([str(mutant.get("uid", "")), id])
	if keys == _keys:
		return
	_keys = keys.duplicate(true)
	_update_pad_fx()
	for rig in _rigs:
		if is_instance_valid(rig):
			remove_child(rig)
			rig.queue_free()
	_rigs.clear()
	for slot in range(2):
		if not parents[slot] is Dictionary or str(parents[slot].get("uid", "")).is_empty():
			continue
		var data: Dictionary = parents[slot]
		var id: String = str(data.get("template_id", data.get("id", "")))
		var prefix: String = Visuals.resolve(id, str(data.get("sheet_prefix", "")), str(data.get("name", "")))
		if prefix == "Unrigged":
			continue
		var definition: Dictionary = Visuals.definition(prefix)
		var rig: Variant = RigScript.new()
		rig.auto_flex = false
		add_child(rig)
		if not rig.build(str(definition.get("rig", "")), str(definition.get("motion", ""))):
			remove_child(rig)
			rig.queue_free()
			continue
		rig.set_meta("slot", slot)
		rig.play("idle", true, 0.0)
		# Backdrop and pad FX first, then rigs, then the selection buttons.
		move_child(rig, mini(2 + _rigs.size(), get_child_count() - 1))
		_rigs.append(rig)
	_position_rigs()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for rig in _rigs:
		if is_instance_valid(rig):
			rig.advance(delta)

func _position_rigs() -> void:
	if not _art or size.x <= 0 or size.y <= 0:
		return
	var source: Vector2 = _art.get_size()
	if source.x <= 0 or source.y <= 0:
		return
	var scale_factor: float = minf(size.x / source.x, size.y / source.y)
	var offset: Vector2 = (size - source * scale_factor) * 0.5
	for rig in _rigs:
		if not is_instance_valid(rig):
			continue
		var slot: int = clampi(int(rig.get_meta("slot", 0)), 0, 1)
		rig.position = offset + PADS[_level][slot] * scale_factor
		var master: Vector2 = rig.master_size
		var rig_scale: float = minf(235.0 / maxf(master.x, 1.0), 220.0 / maxf(master.y, 1.0)) * scale_factor
		rig.scale = Vector2.ONE * maxf(0.001, rig_scale)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_position_rigs()
