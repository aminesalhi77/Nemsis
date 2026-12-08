extends Sprite2D
class_name CombatSpriteAnimator

@export var texture_sheet: Texture2D
@export var h_frames: int = 8
@export var v_frames: int = 4

# Row mapping for 8x4 / 7x4 sprite sheets:
# Row 0: Idle
# Row 1/2: Attack
# Row 2/3: Hurt
# Row 3: Defeat (plays ONCE and locks on final corpse frame!)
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
var _defeat_locked: bool = false

# Per-texture cached first-frame bounding box metrics + per-frame X centroids to eliminate AI sprite sheet jitter!
static var _bbox_cache: Dictionary = {} # instance_id -> Dictionary
var _anchor_center_x: float = 0.0
var _anchor_bottom_y: float = 0.0
var _frame_cx_list: PackedFloat32Array = PackedFloat32Array()
var _has_bbox_calibration: bool = false

func _ready() -> void:
	centered = true
	if texture_sheet:
		texture = texture_sheet

	hframes = maxi(1, h_frames)
	vframes = maxi(1, v_frames)
	calibrate_from_first_frame()
	play_animation("idle")

func calibrate_from_first_frame() -> void:
	centered = true
	var tex: Texture2D = texture if texture else texture_sheet
	if not tex:
		_has_bbox_calibration = false
		return

	var cols: int = maxi(1, hframes)
	var rows: int = maxi(1, vframes)
	var cache_key: String = "%d_%dx%d" % [tex.get_instance_id(), cols, rows]

	if _bbox_cache.has(cache_key):
		var cached: Dictionary = _bbox_cache[cache_key]
		_anchor_center_x = float(cached["anchor_cx"])
		_anchor_bottom_y = float(cached["anchor_bottom_y"])
		_frame_cx_list = cached["frame_cx_list"] as PackedFloat32Array
		_has_bbox_calibration = true
		_apply_stabilized_offset()
		return

	var fw: int = maxi(1, int(floor(float(tex.get_width()) / float(cols))))
	var fh: int = maxi(1, int(floor(float(tex.get_height()) / float(rows))))

	var default_cx: float = float(fw) * 0.5
	var default_bottom: float = float(fh)

	var img: Image = tex.get_image()
	if not img or img.is_empty():
		_anchor_center_x = default_cx
		_anchor_bottom_y = default_bottom
		_frame_cx_list = PackedFloat32Array()
		_has_bbox_calibration = true
		_apply_stabilized_offset()
		return

	# Scan Frame 0 (Row 0, Col 0) opaque pixels to lock visual center X and ground feet Y to Root Node (0,0)
	var f0_bounds: Vector4 = _scan_frame_bbox(img, 0, 0, fw, fh)
	if f0_bounds.z > 0.0:
		_anchor_center_x = f0_bounds.x + f0_bounds.z * 0.5
		_anchor_bottom_y = f0_bounds.y + f0_bounds.w
	else:
		_anchor_center_x = default_cx
		_anchor_bottom_y = default_bottom

	# Also compute horizontal visual center of every frame so inconsistent AI frame margins never slide/jitter!
	var cx_arr := PackedFloat32Array()
	cx_arr.resize(cols * rows)
	for r in range(rows):
		for c in range(cols):
			var idx: int = r * cols + c
			var b: Vector4 = _scan_frame_bbox(img, c * fw, r * fh, fw, fh)
			if b.z > 0.0:
				cx_arr[idx] = b.x + b.z * 0.5
			else:
				cx_arr[idx] = _anchor_center_x

	_frame_cx_list = cx_arr
	_has_bbox_calibration = true
	_bbox_cache[cache_key] = {
		"anchor_cx": _anchor_center_x,
		"anchor_bottom_y": _anchor_bottom_y,
		"frame_cx_list": _frame_cx_list
	}
	_apply_stabilized_offset()

static func _scan_frame_bbox(img: Image, ox: int, oy: int, fw: int, fh: int) -> Vector4:
	var min_x: int = fw
	var max_x: int = -1
	var min_y: int = fh
	var max_y: int = -1
	var img_w: int = img.get_width()
	var img_h: int = img.get_height()
	# Step by 2 pixels for ultra-fast scan with zero startup lag
	var step: int = 2 if fw >= 64 else 1
	var y: int = 0
	while y < fh and (oy + y) < img_h:
		var x: int = 0
		while x < fw and (ox + x) < img_w:
			var c: Color = img.get_pixel(ox + x, oy + y)
			# Ignore transparent pixels (and near-pure-black unkeyed pixels if shader-keyed)
			if c.a > 0.12 and (c.r > 0.04 or c.g > 0.04 or c.b > 0.04):
				if x < min_x: min_x = x
				if x > max_x: max_x = x
				if y < min_y: min_y = y
				if y > max_y: max_y = y
			x += step
		y += step

	if max_x < min_x or max_y < min_y:
		return Vector4(0.0, 0.0, 0.0, 0.0)
	return Vector4(float(min_x), float(min_y), float(max_x - min_x + step), float(max_y - min_y + step))

func _apply_stabilized_offset() -> void:
	centered = true
	var tex: Texture2D = texture if texture else texture_sheet
	if not tex:
		offset = Vector2.ZERO
		return

	var cols: int = maxi(1, hframes)
	var rows: int = maxi(1, vframes)
	var fw: float = float(tex.get_width()) / float(cols)
	var fh: float = float(tex.get_height()) / float(rows)

	if not _has_bbox_calibration:
		# Fallback: centered=true places frame center at (0,0), so offset.y = -fh*0.5 puts frame bottom on Root (0,0)
		offset = Vector2(0.0, -fh * 0.5)
		return

	# With centered = true, local point p in frame [0..fw, 0..fh] renders at:
	#   x_drawn = (+/-)(p.x - fw*0.5) + offset.x  (depending on flip_h)
	#   y_drawn = (p.y - fh*0.5) + offset.y
	# Lock current frame's visual horizontal center to x_drawn = 0 and Frame 0's feet bottom to y_drawn = 0!
	var cur_cx: float = _anchor_center_x
	if current_state == "idle" and frame >= 0 and frame < _frame_cx_list.size():
		cur_cx = _frame_cx_list[frame]

	var sign_x: float = -1.0 if flip_h else 1.0
	var off_x: float = -sign_x * (cur_cx - fw * 0.5)
	var off_y: float = fh * 0.5 - _anchor_bottom_y
	offset = Vector2(off_x, off_y)

func _process(delta: float) -> void:
	# Once defeated and on the final frame, stop advancing forever!
	if _defeat_locked and current_state == "defeat":
		return

	anim_timer += delta * animation_speed
	if anim_timer >= 1.0:
		var steps: int = int(floor(anim_timer))
		anim_timer -= float(steps)

		var active_row: int = _get_active_row()
		var max_frames: int = maxi(1, hframes)
		if active_row >= 0 and active_row < frame_counts_per_row.size():
			max_frames = clampi(frame_counts_per_row[active_row], 1, maxi(1, hframes))

		if current_state == "defeat":
			# Play defeat animation ONCE and freeze permanently on the final corpse frame!
			current_frame_in_anim = mini(current_frame_in_anim + steps, max_frames - 1)
			if current_frame_in_anim >= max_frames - 1:
				_defeat_locked = true
		elif current_state == "attack" or current_state == "hurt":
			current_frame_in_anim = mini(current_frame_in_anim + steps, max_frames - 1)
		else:
			current_frame_in_anim = (current_frame_in_anim + steps) % max_frames

		_update_sprite_frame()

func play_animation(state_name: String) -> void:
	# CRITICAL: Once a unit has died ("defeat"), NEVER reset, restart, or switch back to idle/hurt/attack!
	if current_state == "defeat":
		return

	if state_name == "defeat":
		current_state = "defeat"
		_defeat_locked = false
		current_frame_in_anim = 0
		anim_timer = 0.0
		_update_sprite_frame()
		return

	if current_state == state_name and state_name == "idle":
		return

	current_state = state_name
	current_frame_in_anim = 0
	anim_timer = 0.0
	_update_sprite_frame()

func force_revive_for_new_match() -> void:
	_defeat_locked = false
	current_state = "idle"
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
	var cols: int = maxi(1, hframes)
	var target_row: int = clampi(_get_active_row(), 0, maxi(0, vframes - 1))
	var clamped_col: int = clampi(current_frame_in_anim, 0, cols - 1)
	frame = (target_row * cols) + clamped_col
	_apply_stabilized_offset()
