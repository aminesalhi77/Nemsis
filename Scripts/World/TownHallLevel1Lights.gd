extends Node2D
## Environmental lighting only, authored for the level 1 colonial artwork.
## Coordinates refer to its 1312x1199 image, before the Sprite2D offset.
## The underlying windows are baked into the original art: dark translucent
## overlays simulate rooms turning off without changing the approved image.

const WINDOWS: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(320, 584), Vector2(337, 591), Vector2(337, 640), Vector2(320, 631)]),
	PackedVector2Array([Vector2(577, 727), Vector2(593, 733), Vector2(593, 777), Vector2(577, 770)]),
	PackedVector2Array([Vector2(781, 731), Vector2(796, 724), Vector2(796, 778), Vector2(781, 783)]),
	PackedVector2Array([Vector2(882, 673), Vector2(897, 666), Vector2(897, 719), Vector2(882, 726)]),
	PackedVector2Array([Vector2(984, 613), Vector2(999, 606), Vector2(999, 659), Vector2(984, 666)]),
	PackedVector2Array([Vector2(781, 920), Vector2(796, 914), Vector2(796, 968), Vector2(781, 974)]),
	PackedVector2Array([Vector2(882, 863), Vector2(897, 856), Vector2(897, 909), Vector2(882, 916)]),
	PackedVector2Array([Vector2(984, 803), Vector2(999, 796), Vector2(999, 849), Vector2(984, 856)]),
]
const BEACON: PackedVector2Array = PackedVector2Array([
	Vector2(605, 204), Vector2(610, 206), Vector2(610, 280), Vector2(605, 277)
])
const PERIODS: Array[float] = [13.0, 17.0, 21.0, 15.0, 23.0, 19.0, 26.0, 16.0]
const PHASES: Array[float] = [0.2, 2.8, 1.1, 4.0, 2.0, 5.1, 3.2, 0.9]

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 1 and not _building.is_ghost
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
	# Sprite2D flip_h changes its drawing but does not flip child nodes.
	var mirrored: float = -1.0 if _sprite.flip_h else 1.0
	var origin: Vector2 = _sprite.offset - Vector2(_sprite.texture.get_size()) * 0.5
	position = Vector2(origin.x * mirrored, origin.y)
	scale = Vector2(mirrored, 1.0)
	_elapsed += delta
	_redraw_elapsed += delta
	if _redraw_elapsed >= 0.1:
		_redraw_elapsed = fmod(_redraw_elapsed, 0.1)
		queue_redraw()

func _draw() -> void:
	for i in range(WINDOWS.size()):
		# Unequal periods prevent all rooms switching in lockstep. Long holds and
		# smooth transitions produce an inhabited building, not a warning light.
		var wave: float = sin(_elapsed * TAU / PERIODS[i] + PHASES[i])
		var dark_amount: float = smoothstep(-0.25, 0.4, wave)
		draw_colored_polygon(WINDOWS[i], Color(0.10, 0.065, 0.055, dark_amount * 0.88))
	var pulse: float = 0.12 + 0.13 * (0.5 + 0.5 * sin(_elapsed * TAU / 5.5))
	draw_colored_polygon(BEACON, Color(0.35, 1.0, 1.0, pulse))
