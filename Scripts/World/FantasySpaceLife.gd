extends Node2D
## Visual-only space dust and infrequent shooting star, no input or save state.
@export var field_size: Vector2 = Vector2(1920.0, 1080.0)
@export_range(1, 100, 1) var dust_count: int = 36
@export_range(1.0, 60.0, 1.0) var refresh_fps: float = 24.0

var _dust: Array[Dictionary] = []
var _elapsed: float = 0.0
var _redraw_time: float = 0.0

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 72914
	for i in range(dust_count):
		_dust.append({"position": Vector2(rng.randf(), rng.randf()) * field_size,
			"speed": rng.randf_range(5.0, 14.0), "phase": rng.randf_range(0.0, TAU),
			"radius": rng.randf_range(0.6, 1.4)})
	queue_redraw()

func _process(delta: float) -> void:
	_elapsed += delta
	_redraw_time += delta
	var interval: float = 1.0 / maxf(1.0, refresh_fps)
	if _redraw_time >= interval:
		_redraw_time = fmod(_redraw_time, interval)
		queue_redraw()

func _draw() -> void:
	if field_size.x <= 0.0 or field_size.y <= 0.0:
		return
	for mote: Dictionary in _dust:
		var start: Vector2 = mote["position"]
		var x := fposmod(start.x - _elapsed * float(mote["speed"]), field_size.x)
		var y := fposmod(start.y + sin(_elapsed * 0.35 + float(mote["phase"])) * 10.0, field_size.y)
		var alpha := 0.15 + 0.13 * (0.5 + 0.5 * sin(_elapsed * 1.4 + float(mote["phase"])))
		draw_circle(Vector2(x, y), float(mote["radius"]), Color(0.55, 0.76, 1.0, alpha))
	# A brief meteor every 17 seconds; position changes per cycle and no node is
	# spawned per event. Start and end fade to avoid popping.
	var cycle: float = fposmod(_elapsed, 17.0)
	if cycle < 1.2:
		var progress: float = cycle / 1.2
		var event_index: int = int(floor(_elapsed / 17.0))
		var lane: float = 0.16 + float(event_index % 4) * 0.17
		var head := Vector2(field_size.x * (0.14 + 0.62 * progress), field_size.y * (lane + 0.09 * progress))
		var opacity: float = sin(PI * progress) * 0.7
		draw_line(head - Vector2(64, 12), head, Color(0.62, 0.8, 1.0, opacity * 0.4), 3.0, true)
		draw_circle(head, 2.0, Color(0.9, 0.95, 1.0, opacity))
