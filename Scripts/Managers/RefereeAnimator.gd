extends Sprite2D
class_name RefereeAnimator

enum RefereeState {
	SHOUTING = 0, # Row 0 (Frames 0-7): Shouting/Yelling into microphone
	WAVING = 1,   # Row 1 (Frames 8-15): Waving flags/arms to hype crowd
	POINTING = 2, # Row 2 (Frames 16-23): Pointing at fighters (calling the match)
	CHEERING = 3  # Row 3 (Frames 24-31): Cheering/Celebrating (arms up)
}

@export var sprite_sheet: Texture2D
@export var h_frames: int = 8
@export var v_frames: int = 4
@export var fps: float = 8.0
@export var min_state_duration: float = 2.4
@export var max_state_duration: float = 4.6

var current_row: int = RefereeState.SHOUTING
var current_col: int = 0
var _frame_timer: float = 0.0
var _state_timer: Timer
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	if sprite_sheet:
		texture = sprite_sheet

	hframes = h_frames
	vframes = v_frames
	current_row = RefereeState.SHOUTING
	current_col = 0
	_apply_frame()

	_state_timer = Timer.new()
	_state_timer.name = "RefereeStateTimer"
	_state_timer.one_shot = false
	_state_timer.wait_time = _rng.randf_range(min_state_duration, max_state_duration)
	_state_timer.timeout.connect(_on_state_timer_timeout)
	add_child(_state_timer)
	_state_timer.start()

func _process(delta: float) -> void:
	_frame_timer += delta * maxf(1.0, fps)
	if _frame_timer >= 1.0:
		var steps: int = int(floor(_frame_timer))
		_frame_timer -= float(steps)
		current_col = (current_col + steps) % maxi(1, h_frames)
		_apply_frame()

func _on_state_timer_timeout() -> void:
	# Pick a random animation row among the 4 rows (prefer switching to a new action)
	var candidates: Array[int] = []
	for r in range(v_frames):
		if r != current_row:
			candidates.append(r)

	if not candidates.is_empty():
		current_row = candidates[_rng.randi_range(0, candidates.size() - 1)]
	else:
		current_row = _rng.randi_range(0, maxi(0, v_frames - 1))

	current_col = 0
	_frame_timer = 0.0
	_apply_frame()

	if _state_timer:
		_state_timer.wait_time = _rng.randf_range(min_state_duration, max_state_duration)

func set_referee_state(state: int) -> void:
	current_row = clampi(state, 0, maxi(0, v_frames - 1))
	current_col = 0
	_frame_timer = 0.0
	_apply_frame()
	if _state_timer:
		_state_timer.wait_time = _rng.randf_range(min_state_duration, max_state_duration)
		_state_timer.start()

func _apply_frame() -> void:
	frame = (current_row * h_frames) + current_col
