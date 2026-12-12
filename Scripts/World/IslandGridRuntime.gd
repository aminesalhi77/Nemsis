extends RefCounted
## In-memory island occupancy for placement, movement and expansion.
## No scene nodes, purchases or save writes. IDs are caller-supplied strings.
const Grids = preload("res://Scripts/World/SeparateIslandGrids.gd")
var _islands: Array = []
var _entries: Dictionary = {}
var _occupied: Dictionary = {}

func configure(islands: Array) -> bool:
	if not Grids.layout_valid(islands) or not _entries.is_empty():
		return false
	_islands = islands.duplicate(true)
	_occupied.clear()
	return true

## For an existing ID, allow its own current cells, so moving or growing does
## not collide with itself. Caller can inspect this before committing changes.
func can_set(id: String, island_id: String, origin: Vector2i, size: Vector2i) -> bool:
	if id.is_empty() or not Grids.layout_valid(_islands):
		return false
	var blocked: Dictionary = {}
	for island_key: Variant in _occupied:
		var cells: Dictionary = _occupied[island_key]
		var blockers: Dictionary = {}
		for cell: Variant in cells:
			if cells[cell] != id:
				blockers[cell] = true
		blocked[island_key] = blockers
	return Grids.can_place(island_id, origin, size, _islands, blocked)

## All validation precedes mutation. On failure, the existing entry and every
## occupied cell are untouched. On success, old cells are replaced atomically.
func set_footprint(id: String, island_id: String, origin: Vector2i, size: Vector2i) -> bool:
	if not can_set(id, island_id, origin, size):
		return false
	_erase_entry_cells(id)
	if not _occupied.has(island_id):
		_occupied[island_id] = {}
	for x in range(origin.x, origin.x + size.x):
		for y in range(origin.y, origin.y + size.y):
			_occupied[island_id][Vector2i(x, y)] = id
	_entries[id] = {"island_id": island_id, "origin": origin, "size": size}
	return true

func remove(id: String) -> bool:
	if not _entries.has(id):
		return false
	_erase_entry_cells(id)
	_entries.erase(id)
	return true

func clear() -> void:
	_entries.clear()
	_occupied.clear()

func entries_snapshot() -> Dictionary:
	return _entries.duplicate(true)

func occupancy_snapshot() -> Dictionary:
	return _occupied.duplicate(true)

func _erase_entry_cells(id: String) -> void:
	if not _entries.has(id):
		return
	var entry: Dictionary = _entries[id]
	var island_id: String = entry["island_id"]
	var origin: Vector2i = entry["origin"]
	var size: Vector2i = entry["size"]
	var cells: Dictionary = _occupied.get(island_id, {})
	for x in range(origin.x, origin.x + size.x):
		for y in range(origin.y, origin.y + size.y):
			var cell := Vector2i(x, y)
			if cells.get(cell) == id:
				cells.erase(cell)
	if cells.is_empty():
		_occupied.erase(island_id)
