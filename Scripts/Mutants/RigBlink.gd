extends Node2D
## Small independent eyelid pass; never scales the head or the eye artwork.
var eyes: Array = []
var lid_color: Color = Color("edb743")
var _rng := RandomNumberGenerator.new()
var _wait: float = 3.1
var _time: float = -1.0
var _amount: float = 0.0

func _ready() -> void:
	_rng.randomize()
	_wait = _rng.randf_range(1.2, 4.0)

func tick(delta: float, defeated: bool = false) -> void:
	_amount = 0.0
	_wait -= delta
	if _time < 0.0 and _wait <= 0.0:
		_time = 0.0
	if _time >= 0.0:
		_time += delta
		_amount = sin(clampf(_time / 0.16, 0, 1) * PI)
		if _time >= 0.16:
			_time = -1.0
			_wait = _rng.randf_range(2.8, 6.4)
			_amount = 0.0
	if defeated:
		_amount = 1.0
	queue_redraw()

func _draw() -> void:
	if _amount < 0.02:
		return
	for eye in eyes:
		_eye(Vector2(float(eye[0]), float(eye[1])), Vector2(float(eye[2]), float(eye[3])))

func _eye(center: Vector2, radii: Vector2) -> void:
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var cut: float = lerpf(-radii.y, radii.y, _amount)
	for i in range(41):
		var x: float = lerpf(-radii.x, radii.x, float(i) / 40.0)
		var y: float = radii.y * sqrt(maxf(0, 1.0 - x * x / (radii.x * radii.x)))
		if -y <= cut:
			top.append(center + Vector2(x, -y))
			bottom.append(center + Vector2(x, minf(y, cut)))
	if top.size() < 2:
		return
	var shape: PackedVector2Array = top.duplicate()
	bottom.reverse()
	shape.append_array(bottom)
	draw_colored_polygon(shape, lid_color)
	if _amount > 0.92:
		draw_arc(center + Vector2(0, -4), radii.x * 0.78, 0.2, PI - 0.2, 18, Color("30282a"), 4.0, true)
