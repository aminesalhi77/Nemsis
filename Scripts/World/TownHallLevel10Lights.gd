extends Node2D
## Final Town Hall: independently timed windows and coordinated spire/dome glow.
## All coordinates are in the source texture's 1312x1199 pixel space.
const WINDOWS: Array[Rect2] = [
	Rect2(357, 561, 5, 18), Rect2(369, 567, 6, 18), Rect2(382, 574, 6, 18),
	Rect2(395, 581, 6, 18), Rect2(419, 594, 6, 18), Rect2(432, 601, 4, 15),
	Rect2(321, 624, 7, 23), Rect2(334, 631, 7, 23), Rect2(348, 638, 7, 24),
	Rect2(362, 646, 7, 24), Rect2(376, 654, 6, 22),
	Rect2(269, 708, 4, 7), Rect2(280, 713, 5, 8), Rect2(290, 718, 4, 7),
	Rect2(797, 794, 5, 18), Rect2(810, 801, 7, 20), Rect2(837, 817, 7, 20),
	Rect2(859, 828, 6, 17), Rect2(872, 835, 5, 17), Rect2(889, 843, 6, 18),
	Rect2(790, 875, 7, 28), Rect2(806, 884, 7, 30), Rect2(860, 916, 8, 26),
	Rect2(875, 928, 5, 20), Rect2(305, 892, 4, 30),
	Rect2(560, 1022, 4, 34), Rect2(753, 1016, 4, 37),
]

var _elapsed := 0.0
var _redraw_elapsed := 0.0
@onready var _sprite: Sprite2D = get_parent() as Sprite2D
@onready var _building: Building = _sprite.get_parent() as Building if _sprite else null

func _process(delta: float) -> void:
	if not _sprite or not _building:
		visible = false
		return
	visible = _building.current_level == 10 and not _building.is_ghost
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
	if not _building or _building.is_ghost:
		return
	for i in range(WINDOWS.size()):
		var period: float = 17.0 + float((i * 7) % 14)
		var wave: float = sin(_elapsed * TAU / period + float((i * 11) % 31) * 0.2)
		draw_rect(WINDOWS[i], Color(0.025, 0.12, 0.17, smoothstep(-0.25, 0.4, wave) * 0.76))
	# One slow shared energy cycle keeps the beacon, reactor and dome in harmony.
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * TAU / 7.5)
	var glow: float = 0.035 + 0.055 * pulse
	# Keep the dome's gold ribs and glass detail visible beneath the glow.
	draw_set_transform(Vector2(654, 485), 0.0, Vector2(1.55, 0.46))
	draw_circle(Vector2.ZERO, 40.0, Color(0.3, 0.9, 1.0, glow))
	draw_circle(Vector2.ZERO, 22.0, Color(0.6, 1.0, 1.0, glow * 0.65))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Gentle additive-looking highlights, contained inside the existing reactor.
	draw_rect(Rect2(642, 338, 20, 45), Color(0.4, 0.95, 1.0, glow * 0.75))
	draw_circle(Vector2(652, 140), 5.0, Color(0.55, 1.0, 1.0, 0.10 + 0.22 * pulse))
	draw_arc(Vector2(652, 140), 9.0 + 3.0 * pulse, 0.0, TAU, 20, Color(0.45, 0.94, 1.0, 0.06 + 0.10 * pulse), 2.0, true)
