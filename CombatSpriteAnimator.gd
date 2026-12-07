extends Sprite2D
class_name CombatSpriteAnimator

@export var texture_sheet: Texture2D
@export var h_frames: int = 8
@export var v_frames: int = 4

# Row mapping according to your 8x4 sheet layout:
# Row 0: Idle
# Row 1: (Unused or custom action)
# Row 2: Attack
# Row 3: Hurt / Defeat
@export var idle_row: int = 0
@export var attack_row: int = 2
@export var hurt_row: int = 3
@export var defeat_row: int = 3

# Frame counts per row matching [Idle, Row 1, Attack, Hurt/Defeat]
@export var frame_counts_per_row: Array[int] = [6, 8, 8, 8]

@export var animation_speed: float = 8.0 # frames per second

var current_state: String = "idle"
var anim_timer: float = 0.0
var current_frame_in_anim: int = 0

func _ready() -> void:
	if texture_sheet:
		texture = texture_sheet
	
	hframes = h_frames
	vframes = v_frames
	play_animation("idle")

func _process(delta: float) -> void:
	anim_timer += delta * animation_speed
	if anim_timer >= 1.0:
		anim_timer = 0.0
		
		var active_row = _get_active_row()
		var max_frames = 8
		if active_row >= 0 and active_row < frame_counts_per_row.size():
			max_frames = frame_counts_per_row[active_row]
			
		if current_state == "defeat":
			# Stop on the last frame of defeat/hurt row
			current_frame_in_anim = min(current_frame_in_anim + 1, max_frames - 1)
		else:
			current_frame_in_anim = (current_frame_in_anim + 1) % max_frames
			
		_update_sprite_frame()

func play_animation(state_name: String) -> void:
	current_state = state_name
	current_frame_in_anim = 0
	anim_timer = 0.0
	_update_sprite_frame()

func _get_active_row() -> int:
	match current_state:
		"idle":
			return idle_row
		"attack":
			return attack_row
		"hurt":
			return hurt_row
		"defeat":
			return defeat_row
	return idle_row

func _update_sprite_frame() -> void:
	var target_row = _get_active_row()
	frame = (target_row * h_frames) + current_frame_in_anim
