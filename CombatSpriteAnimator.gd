extends Sprite2D
class_name CombatSpriteAnimator

signal animation_finished(state_name: String)

@export var texture_sheet: Texture2D
@export var idle_sheet: Texture2D
@export var attack_sheet: Texture2D
@export var hurt_sheet: Texture2D
@export var die_sheet: Texture2D

@export var h_frames: int = 4
@export var v_frames: int = 2
@export var total_frames: int = 8
@export var animation_speed: float = 10.0 # frames per second

var current_state: String = "idle"
var anim_timer: float = 0.0
var current_frame_in_anim: int = 0
var _defeat_locked: bool = false

# Per-texture cached first-frame bounding box metrics + per-frame X centroids to eliminate any jitter!
static var _bbox_cache: Dictionary = {} # cache_key -> Dictionary
var _anchor_center_x: float = 0.0
var _anchor_bottom_y: float = 0.0
var _frame_cx_list: PackedFloat32Array = PackedFloat32Array()
var _has_bbox_calibration: bool = false

func _ready() -> void:
	centered = true
	hframes = 4
	vframes = 2
	h_frames = 4
	v_frames = 2
	if not idle_sheet and texture_sheet:
		idle_sheet = texture_sheet
	if idle_sheet and not texture:
		texture = idle_sheet
	calibrate_from_first_frame()
	play_animation("idle")

func configure_mutant_sheets(
	p_idle: Texture2D,
	p_attack: Texture2D = null,
	p_hurt: Texture2D = null,
	p_die: Texture2D = null
) -> void:
	centered = true
	h_frames = 4
	v_frames = 2
	hframes = 4
	vframes = 2
	total_frames = 8
	idle_sheet = p_idle
	attack_sheet = p_attack if p_attack else p_idle
	hurt_sheet = p_hurt if p_hurt else p_idle
	die_sheet = p_die if p_die else p_idle
	texture_sheet = idle_sheet
	texture = _get_sheet_for_state(current_state)
	calibrate_from_first_frame()
	_update_sprite_frame()

func _get_sheet_for_state(state_name: String) -> Texture2D:
	match state_name:
		"attack":
			return attack_sheet if attack_sheet else (idle_sheet if idle_sheet else texture_sheet)
		"hurt":
			return hurt_sheet if hurt_sheet else (idle_sheet if idle_sheet else texture_sheet)
		"defeat", "die":
			return die_sheet if die_sheet else (idle_sheet if idle_sheet else texture_sheet)
		_:
			return idle_sheet if idle_sheet else texture_sheet

func calibrate_from_first_frame() -> void:
	centered = true
	var ref_tex: Texture2D = idle_sheet if idle_sheet else (texture if texture else texture_sheet)
	if not ref_tex:
		_has_bbox_calibration = false
		_apply_stabilized_offset()
		return

	var cols: int = maxi(1, hframes)
	var rows: int = maxi(1, vframes)
	var cache_key: String = "%d_%dx%d" % [ref_tex.get_instance_id(), cols, rows]

	if _bbox_cache.has(cache_key):
		var cached: Dictionary = _bbox_cache[cache_key]
		_anchor_center_x = float(cached["anchor_cx"])
		_anchor_bottom_y = float(cached["anchor_bottom_y"])
		_frame_cx_list = cached["frame_cx_list"] as PackedFloat32Array
		_has_bbox_calibration = true
		_apply_stabilized_offset()
		return

	var fw: int = maxi(1, int(floor(float(ref_tex.get_width()) / float(cols))))
	var fh: int = maxi(1, int(floor(float(ref_tex.get_height()) / float(rows))))

	var default_cx: float = float(fw) * 0.5
	var default_bottom: float = float(fh)

	var img: Image = ref_tex.get_image()
	if not img or img.is_empty():
		_anchor_center_x = default_cx
		_anchor_bottom_y = default_bottom
		_frame_cx_list = PackedFloat32Array()
		_has_bbox_calibration = true
		_apply_stabilized_offset()
		return

	# Scan Frame 0 (Row 0, Col 0) foreground pixels to lock visual center X and ground feet Y to FighterSlotRoot (0,0)
	var f0_bounds: Vector4 = _scan_frame_bbox(img, 0, 0, fw, fh)
	if f0_bounds.z > 0.0:
		_anchor_center_x = f0_bounds.x + f0_bounds.z * 0.5
		_anchor_bottom_y = f0_bounds.y + f0_bounds.w
	else:
		_anchor_center_x = default_cx
		_anchor_bottom_y = default_bottom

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

static func _is_foreground_pixel(c: Color) -> bool:
	if c.a <= 0.12:
		return false
	# Ignore pure Magenta (#FF00FF) chroma-key background pixels!
	var mag_dom: float = minf(c.r, c.b) - c.g
	if c.r > 0.80 and c.b > 0.80 and c.g < 0.22 and mag_dom > 0.60:
		return false
	return true

static func _scan_frame_bbox(img: Image, ox: int, oy: int, fw: int, fh: int) -> Vector4:
	var min_x: int = fw
	var max_x: int = -1
	var min_y: int = fh
	var max_y: int = -1
	var img_w: int = img.get_width()
	var img_h: int = img.get_height()
	var step: int = 2 if fw >= 64 else 1
	var y: int = 0
	while y < fh and (oy + y) < img_h:
		var x: int = 0
		while x < fw and (ox + x) < img_w:
			var c: Color = img.get_pixel(ox + x, oy + y)
			if _is_foreground_pixel(c):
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
	var tex: Texture2D = texture if texture else (idle_sheet if idle_sheet else texture_sheet)
	if not tex:
		offset = Vector2.ZERO
		return

	var cols: int = maxi(1, hframes)
	var rows: int = maxi(1, vframes)
	var fw: float = float(tex.get_width()) / float(cols)
	var fh: float = float(tex.get_height()) / float(rows)

	if not _has_bbox_calibration:
		offset = Vector2(0.0, -fh * 0.5)
		return

	# Lock visual center X and Frame 0 feet Y to FighterSlotRoot (0,0) with zero jitter across all 4 sheets!
	var cur_cx: float = _anchor_center_x
	if current_state == "idle" and frame >= 0 and frame < _frame_cx_list.size():
		cur_cx = _frame_cx_list[frame]

	var sign_x: float = -1.0 if flip_h else 1.0
	var off_x: float = -sign_x * (cur_cx - fw * 0.5)
	var off_y: float = fh * 0.5 - _anchor_bottom_y
	offset = Vector2(off_x, off_y)

func _process(delta: float) -> void:
	# Once defeated and on frame 7 (the final frame), stop advancing forever so it never loops!
	if _defeat_locked and current_state == "defeat":
		return

	var max_frames: int = maxi(1, mini(total_frames, maxi(1, hframes) * maxi(1, vframes)))
	anim_timer += delta * animation_speed
	if anim_timer >= 1.0:
		var steps: int = int(floor(anim_timer))
		anim_timer -= float(steps)

		if current_state == "defeat":
			current_frame_in_anim = mini(current_frame_in_anim + steps, max_frames - 1)
			_update_sprite_frame()
			if current_frame_in_anim >= max_frames - 1:
				_defeat_locked = true
				animation_finished.emit("defeat")
		elif current_state == "attack" or current_state == "hurt":
			var finished_state: String = current_state
			if current_frame_in_anim + steps >= max_frames:
				# Completed frames 0..7 -> swap cleanly back to Idle sheet on frame 0!
				current_frame_in_anim = max_frames - 1
				_update_sprite_frame()
				play_animation("idle")
				animation_finished.emit(finished_state)
			else:
				current_frame_in_anim += steps
				_update_sprite_frame()
		else:
			# Idle loops seamlessly across frames 0 to 7 across the 4x2 grid!
			current_frame_in_anim = (current_frame_in_anim + steps) % max_frames
			_update_sprite_frame()

func play_animation(state_name: String) -> void:
	var norm_state: String = "defeat" if state_name == "die" else state_name

	# CRITICAL: Once a unit has died ("defeat"), NEVER reset, restart, or switch back to idle/hurt/attack!
	if current_state == "defeat":
		return

	if norm_state == "defeat":
		current_state = "defeat"
		_defeat_locked = false
		current_frame_in_anim = 0
		anim_timer = 0.0
		var d_tex: Texture2D = _get_sheet_for_state("defeat")
		if d_tex:
			texture = d_tex
		_update_sprite_frame()
		return

	if current_state == norm_state and norm_state == "idle":
		var cur_idle_tex: Texture2D = _get_sheet_for_state("idle")
		if cur_idle_tex and texture != cur_idle_tex:
			texture = cur_idle_tex
			_update_sprite_frame()
		return

	current_state = norm_state
	current_frame_in_anim = 0
	anim_timer = 0.0
	var next_tex: Texture2D = _get_sheet_for_state(norm_state)
	if next_tex:
		texture = next_tex
	_update_sprite_frame()

func force_revive_for_new_match() -> void:
	_defeat_locked = false
	current_state = "idle"
	current_frame_in_anim = 0
	anim_timer = 0.0
	var i_tex: Texture2D = _get_sheet_for_state("idle")
	if i_tex:
		texture = i_tex
	_update_sprite_frame()

func _update_sprite_frame() -> void:
	var total_cells: int = maxi(1, hframes * vframes)
	frame = clampi(current_frame_in_anim, 0, total_cells - 1)
	_apply_stabilized_offset()
