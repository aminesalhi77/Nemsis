extends Node2D
## Level 3 environment effects, aligned to the 1312x1199 colonial artwork.
## The communications mast is part of the static image and remains fixed.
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
# Small soft overlays within the six existing cyan-white roof lamps.
const ROOF_LAMPS: Array[Vector2] = [
	Vector2(335, 489), Vector2(445, 548), Vector2(557, 608),
	Vector2(793, 613), Vector2(893, 555), Vector2(987, 501),
]
const PERIODS: Array[float] = [18.0, 23.0, 14.0, 21.0, 17.0, 26.0, 19.0, 15.0]
const PHASES: Array[float] = [2.3, 0.9, 4.8, 1.7, 3.4, 5.5, 0.4, 2.6]

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 3 and not _building.is_ghost
	if not visible or not is_visible_in_tree() or not _sprite.texture:
		return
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
		var wave: float = sin(_elapsed * TAU / PERIODS[i] + PHASES[i])
		var dim: float = smoothstep(-0.25, 0.4, wave)
		draw_colored_polygon(WINDOWS[i], Color(0.10, 0.065, 0.055, dim * 0.88))
	# A staggered low-opacity pulse highlights the existing fixtures rather
	# than placing new independent lights on the architecture.
	for i in range(ROOF_LAMPS.size()):
		var pulse: float = 0.12 + 0.18 * (0.5 + 0.5 * sin(_elapsed * TAU / 4.5 - i * 0.7))
		draw_circle(ROOF_LAMPS[i], 4.0, Color(0.4, 1.0, 1.0, pulse))
	# A short radio transmission above the mast, followed by a long quiet gap.
	var burst: float = fposmod(_elapsed, 8.5)
	if burst < 1.6:
		var t: float = burst / 1.6
		var origin := Vector2(648, 135)
		var opacity: float = (1.0 - t) * 0.55
		draw_arc(origin, 14.0 + t * 21.0, -2.6, -0.54, 18, Color(0.4, 0.95, 1.0, opacity), 3.0, true)
		draw_arc(origin, 24.0 + t * 21.0, -2.6, -0.54, 18, Color(0.4, 0.95, 1.0, opacity * 0.6), 2.5, true)
