extends Sprite2D
class_name CombatSpriteAnimator

## Frame-flipbook mutant animator for the 4x2 (8 cell) HD sheets.
##
## Two things matter for presentation quality:
##  * The state machine is AWAITABLE. Every state has a real frame count and the
##    attack state emits `impact_reached` on the exact frame the drawn pose makes
##    contact, so combat visuals never sleep on guessed timings.
##  * Anchoring is measured (per state) instead of eyeballed, so the mutant does
##    not slide when the sheet swaps and its feet sit on the ground line.

signal animation_finished(state_name: String)
signal impact_reached(state_name: String)

const STATE_IDLE: String = "idle"
const STATE_ATTACK: String = "attack"
const STATE_HURT: String = "hurt"
const STATE_DIE: String = "die"
const STATE_FLEX: String = "flex"

const ALL_STATES: Array[String] = ["idle", "attack", "hurt", "die", "flex"]
## States that stop on their last frame and never auto-return to idle.
const HOLD_STATES: Array[String] = ["die"]
## States that play once and then fall back to idle.
const ONE_SHOT_STATES: Array[String] = ["attack", "hurt", "flex"]

const DEFAULT_IMPACT_FRAME: int = 4
const METRICS_PATH: String = "res://Data/mutant_sheet_metrics.json"
## Hand-tuned per-mutant nudges (e.g. a mutant drawn squatting needs its ground
## line raised). Format: { "MagmaGolem": { "ground_offset": -4.0 } }
const OVERRIDES_PATH: String = "res://Data/mutant_rig_overrides.json"

@export var texture_sheet: Texture2D
@export var idle_sheet: Texture2D
@export var attack_sheet: Texture2D
@export var hurt_sheet: Texture2D
@export var die_sheet: Texture2D
@export var flex_sheet: Texture2D

@export var h_frames: int = 4
@export var v_frames: int = 2
@export var animation_speed: float = 10.0
## Optional explicit override; 0 means "derive from the grid".
@export var total_frames: int = 0

var current_state: String = STATE_IDLE
var current_frame_in_anim: int = 0
var anim_timer: float = 0.0
var impact_frame: int = DEFAULT_IMPACT_FRAME
var sheet_prefix: String = ""
## Keeps the idle loop from being restarted (which would hitch) by repeated calls.
var _defeat_locked: bool = false
var _finished_emitted: bool = false
var _impact_emitted: bool = false
var _wants_idle_after_oneshot: bool = true

# --- metrics -----------------------------------------------------------------
# prefix -> { "cell": [w, h], "impact": int, "states": { state: { "cx": [...],
# "top": float, "bottom": float, "frames": int } } }
static var _metrics_cache: Dictionary = {}
static var _metrics_loaded: bool = false
static var _overrides_cache: Dictionary = {}
static var _overrides_loaded: bool = false
var _metrics: Dictionary = {}

# Fallback (unknown art) bbox calibration, computed from frame 0 only.
var _fallback_anchor: Vector2 = Vector2.ZERO
var _fallback_idle_cx: PackedFloat32Array = PackedFloat32Array()
var _has_fallback: bool = false

func _ready() -> void:
	centered = true
	hframes = maxi(1, h_frames)
	vframes = maxi(1, v_frames)
	if idle_sheet == null and texture_sheet != null:
		idle_sheet = texture_sheet
	if idle_sheet != null and texture == null:
		texture = idle_sheet
	_refresh_metrics()
	_apply_stabilized_offset()
	if current_state == STATE_IDLE:
		_update_sprite_frame()

# --- public API ---------------------------------------------------------------

func configure_mutant_sheets(
	p_idle: Texture2D,
	p_attack: Texture2D = null,
	p_hurt: Texture2D = null,
	p_die: Texture2D = null,
	p_flex: Texture2D = null,
	p_prefix: String = ""
) -> void:
	centered = true
	h_frames = 4
	v_frames = 2
	hframes = 4
	vframes = 2
	idle_sheet = p_idle
	attack_sheet = p_attack if p_attack else p_idle
	hurt_sheet = p_hurt if p_hurt else p_idle
	die_sheet = p_die if p_die else p_idle
	flex_sheet = p_flex
	texture_sheet = idle_sheet
	if not p_prefix.is_empty():
		sheet_prefix = p_prefix
	_refresh_metrics()
	# A fresh squad must never inherit a stale death lock or half-finished state.
	_defeat_locked = false
	current_state = STATE_IDLE
	current_frame_in_anim = 0
	anim_timer = 0.0
	_finished_emitted = false
	_impact_emitted = false
	texture = _sheet_for_state(STATE_IDLE) if _sheet_for_state(STATE_IDLE) else texture
	_update_sprite_frame()

func set_animation_speed(speed: float) -> void:
	animation_speed = maxf(0.5, speed)

## Seconds (game time) from the first attack frame to the drawn contact pose.
func get_impact_time() -> float:
	return float(clampi(impact_frame, 1, frames_in_state(STATE_ATTACK) - 1)) / maxf(0.5, animation_speed)

func frames_in_state(state_name: String) -> int:
	var st: String = _normalize_state(state_name)
	var tex: Texture2D = _sheet_for_state(st)
	if tex == null:
		return maxi(1, total_frames if total_frames > 0 else 8)
	var cols: int = maxi(1, hframes)
	var rows: int = maxi(1, vframes)
	var grid_frames: int = cols * rows
	if total_frames > 0:
		return maxi(1, mini(total_frames, grid_frames))
	return grid_frames

func is_playing(state_name: String) -> bool:
	return current_state == _normalize_state(state_name)

## Visual height in world units (used for HP bars, arrows and hitboxes).
func get_visual_height() -> float:
	var st: Dictionary = _state_metrics(STATE_IDLE)
	if not st.is_empty():
		var top: float = float(st.get("top", 0.0))
		var bottom: float = float(st.get("bottom", 0.0))
		var h: float = absf(bottom - top)
		if h > 1.0:
			return h * absf(scale.y)
	return 116.0

## Width of the current state's widest frame, in world units. Used so wide attack
## poses are not clipped by neighbouring slots.
func get_visual_width(state_name: String = "") -> float:
	var st_name: String = _normalize_state(state_name) if not state_name.is_empty() else current_state
	var st: Dictionary = _state_metrics(st_name)
	var w: float = float(st.get("width", 0.0))
	if w <= 0.0:
		var idle_st: Dictionary = _state_metrics(STATE_IDLE)
		w = float(idle_st.get("width", 0.0))
	if w <= 0.0:
		w = _cell_size().x
	return w * absf(scale.x)

## Uniform display scale that fits `target_height` world units to the mutant's own
## silhouette and keeps the widest attack pose inside `max_width`.
func suggest_display_scale(target_height: float, max_width: float = 0.0) -> float:
	var idle_st: Dictionary = _state_metrics(STATE_IDLE)
	var cell: Vector2 = _cell_size()
	var silhouette_h: float = 0.0
	if not idle_st.is_empty():
		silhouette_h = absf(float(idle_st.get("bottom", cell.y)) - float(idle_st.get("top", 0.0)))
	if silhouette_h <= 1.0:
		silhouette_h = cell.y
	var by_height: float = target_height / silhouette_h
	var by_width: float = by_height
	if max_width > 0.0:
		var widest: float = 0.0
		for st_name in ALL_STATES:
			var st: Dictionary = _state_metrics(st_name)
			widest = maxf(widest, float(st.get("width", 0.0)))
		if widest <= 0.0:
			widest = cell.x
		by_width = max_width / widest
	return clampf(minf(by_height, by_width), 0.05, 3.0)

func play_animation(state_name: String) -> void:
	var norm: String = _normalize_state(state_name)

	# A dead mutant stays dead until the match is reset.
	if _defeat_locked:
		return

	if norm == current_state:
		if norm == STATE_IDLE:
			var idle_tex: Texture2D = _sheet_for_state(STATE_IDLE)
			if idle_tex != null and texture != idle_tex:
				texture = idle_tex
				_update_sprite_frame()
		return

	current_state = norm
	current_frame_in_anim = 0
	anim_timer = 0.0
	_finished_emitted = false
	_impact_emitted = false
	_wants_idle_after_oneshot = true
	var next_tex: Texture2D = _sheet_for_state(norm)
	if next_tex != null:
		texture = next_tex
	_update_sprite_frame()

## Play a state and return when it has finished (or been interrupted).
func play_state_and_wait(state_name: String, max_wait: float = 4.0) -> void:
	play_animation(state_name)
	await wait_for_state_end(state_name, max_wait)

## Poll-based so it stays correct while hit-stop freezes Engine.time_scale.
func wait_for_state_end(state_name: String, max_wait: float = 4.0) -> void:
	var norm: String = _normalize_state(state_name)
	if _finished_emitted and current_state == norm:
		return
	var started_ms: int = Time.get_ticks_msec()
	while is_inside_tree() and current_state == norm and not _finished_emitted:
		await get_tree().process_frame
		if Time.get_ticks_msec() - started_ms > int(max_wait * 1000.0):
			return

## Wait for the drawn contact frame of the current attack.
func wait_for_impact(max_wait: float = 3.0) -> void:
	if _impact_emitted:
		return
	var started_ms: int = Time.get_ticks_msec()
	while is_inside_tree() and not _impact_emitted:
		await get_tree().process_frame
		if Time.get_ticks_msec() - started_ms > int(max_wait * 1000.0):
			return

func force_revive_for_new_match() -> void:
	_defeat_locked = false
	current_state = STATE_IDLE
	current_frame_in_anim = 0
	anim_timer = 0.0
	_finished_emitted = false
	_impact_emitted = false
	var idle_tex: Texture2D = _sheet_for_state(STATE_IDLE)
	if idle_tex != null:
		texture = idle_tex
	_update_sprite_frame()

# --- state machine ------------------------------------------------------------

func _process(delta: float) -> void:
	if _defeat_locked:
		return

	var frames: int = frames_in_state(current_state)
	if frames <= 1:
		return

	anim_timer += delta * maxf(0.5, animation_speed)
	if anim_timer < 1.0:
		return
	var steps: int = int(floor(anim_timer))
	anim_timer -= float(steps)

	var previous_frame: int = current_frame_in_anim

	if current_state == STATE_IDLE:
		current_frame_in_anim = (current_frame_in_anim + steps) % frames
		_update_sprite_frame()
		return

	if current_state in HOLD_STATES:
		current_frame_in_anim = mini(current_frame_in_anim + steps, frames - 1)
		_update_sprite_frame()
		if current_frame_in_anim >= frames - 1:
			_defeat_locked = true
			_emit_finished_once()
		return

	# attack / hurt / flex: play once, announce, then fall back to idle.
	var next_frame: int = current_frame_in_anim + steps
	if next_frame >= frames - 1:
		current_frame_in_anim = frames - 1
		_update_sprite_frame()
		_emit_finished_once()
		if _wants_idle_after_oneshot:
			current_state = STATE_IDLE
			current_frame_in_anim = 0
			anim_timer = 0.0
			_impact_emitted = false
			var idle_tex: Texture2D = _sheet_for_state(STATE_IDLE)
			if idle_tex != null:
				texture = idle_tex
			_update_sprite_frame()
	else:
		current_frame_in_anim = next_frame
		_update_sprite_frame()

	_maybe_emit_impact(previous_frame)

func _emit_finished_once() -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	animation_finished.emit(current_state)

func _maybe_emit_impact(previous_frame: int) -> void:
	if _impact_emitted or current_state != STATE_ATTACK:
		return
	if current_frame_in_anim >= impact_frame and previous_frame < impact_frame:
		_impact_emitted = true
		impact_reached.emit(STATE_ATTACK)

func _normalize_state(state_name: String) -> String:
	match state_name:
		"defeat", "die", "death":
			return STATE_DIE
		"attack", "strike":
			return STATE_ATTACK
		"hurt", "hit":
			return STATE_HURT
		"flex", "taunt":
			return STATE_FLEX
		_:
			return STATE_IDLE

func _sheet_for_state(state_name: String) -> Texture2D:
	var fallback: Texture2D = idle_sheet if idle_sheet != null else texture_sheet
	match _normalize_state(state_name):
		STATE_ATTACK:
			return attack_sheet if attack_sheet != null else fallback
		STATE_HURT:
			return hurt_sheet if hurt_sheet != null else fallback
		STATE_DIE:
			return die_sheet if die_sheet != null else fallback
		STATE_FLEX:
			return flex_sheet if flex_sheet != null else null
		_:
			return fallback

func has_state(state_name: String) -> bool:
	if _normalize_state(state_name) == STATE_FLEX:
		return flex_sheet != null
	return _sheet_for_state(state_name) != null

# --- metrics / anchoring ------------------------------------------------------

static func _load_metrics() -> void:
	if _metrics_loaded:
		return
	_metrics_loaded = true
	_metrics_cache.clear()
	if not FileAccess.file_exists(METRICS_PATH):
		return
	var file: FileAccess = FileAccess.open(METRICS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_metrics_cache = parsed as Dictionary

static func _load_overrides() -> void:
	if _overrides_loaded:
		return
	_overrides_loaded = true
	_overrides_cache.clear()
	if not FileAccess.file_exists(OVERRIDES_PATH):
		return
	var file: FileAccess = FileAccess.open(OVERRIDES_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_overrides_cache = parsed as Dictionary

func _refresh_metrics() -> void:
	_load_metrics()
	_load_overrides()
	_metrics = {}
	_has_fallback = false
	_fallback_idle_cx = PackedFloat32Array()

	var prefix: String = sheet_prefix
	if prefix.is_empty() and idle_sheet != null:
		prefix = _prefix_from_filename(idle_sheet.resource_path)
	if not prefix.is_empty():
		_metrics = (_metrics_cache.get(prefix, {}) as Dictionary)

	if _metrics.is_empty():
		_build_fallback_metrics()

	impact_frame = _resolve_impact_frame()

func _resolve_impact_frame() -> int:
	var from_metrics: int = int(_metrics.get("impact", -1))
	if from_metrics > 0:
		return from_metrics
	for key in _metrics_cache.keys():
		if prefix_match(str(key), sheet_prefix):
			return int((_metrics_cache[key] as Dictionary).get("impact", DEFAULT_IMPACT_FRAME))
	if not sheet_prefix.is_empty() and _metrics_cache.has(sheet_prefix):
		return int((_metrics_cache[sheet_prefix] as Dictionary).get("impact", DEFAULT_IMPACT_FRAME))
	return DEFAULT_IMPACT_FRAME

static func prefix_match(a: String, b: String) -> bool:
	return not a.is_empty() and not b.is_empty() and a.to_lower() == b.to_lower()

static func _prefix_from_filename(path: String) -> String:
	var base: String = path.get_file().get_basename()
	var idx: int = base.rfind("_")
	return base.substr(0, idx) if idx > 0 else base

## Static lookup of `Data/mutant_sheet_metrics.json` for any mutant prefix. Used
## by UI code (portraits) that has no animator instance at hand.
static func get_state_metrics(prefix: String, state_name: String) -> Dictionary:
	_load_metrics()
	var entry: Variant = _metrics_cache.get(prefix, null)
	if entry is not Dictionary:
		return {}
	var states: Dictionary = (entry as Dictionary).get("states", {}) as Dictionary
	var key: String = state_name.to_lower()
	if states.has(key):
		return states[key] as Dictionary
	if states.has(STATE_IDLE):
		return states[STATE_IDLE] as Dictionary
	return {}

func _state_metrics(state_name: String) -> Dictionary:
	var states: Dictionary = _metrics.get("states", {}) as Dictionary
	var key: String = _normalize_state(state_name)
	if states.has(key):
		return states[key] as Dictionary
	if states.has(STATE_IDLE):
		return states[STATE_IDLE] as Dictionary
	return {}

func _cell_size() -> Vector2:
	var cell: Array = _metrics.get("cell", []) as Array
	if cell.size() == 2:
		return Vector2(float(cell[0]), float(cell[1]))
	var tex: Texture2D = texture if texture != null else _sheet_for_state(STATE_IDLE)
	if tex == null:
		return Vector2(512.0, 512.0)
	return Vector2(float(tex.get_width()) / float(maxi(1, hframes)), float(tex.get_height()) / float(maxi(1, vframes)))

## Ground line for a state. Idle and die keep their own silhouette bottom so the
## corpse lands on the floor; attack/hurt reuse the idle line so the body does not
## hop when the sheet swaps.
## Optional manual ground nudge for art that is drawn squatting/cropped.
func _ground_offset() -> float:
	if sheet_prefix.is_empty():
		return 0.0
	var entry: Variant = _overrides_cache.get(sheet_prefix, null)
	if entry is Dictionary:
		return float((entry as Dictionary).get("ground_offset", 0.0))
	return 0.0

func _ground_y(state_name: String = "") -> float:
	var st_name: String = _normalize_state(state_name) if not state_name.is_empty() else current_state
	var cell: Vector2 = _cell_size()
	if st_name == STATE_DIE or st_name == STATE_IDLE:
		var own: Dictionary = _state_metrics(st_name)
		if not own.is_empty():
			return clampf(float(own.get("bottom", cell.y)), 1.0, cell.y)
	var idle_m: Dictionary = _state_metrics(STATE_IDLE)
	if idle_m.is_empty():
		if _has_fallback:
			return _fallback_anchor.y
		return cell.y
	return clampf(float(idle_m.get("bottom", cell.y)), 1.0, cell.y)

func _state_center_x(state_name: String) -> float:
	var st: Dictionary = _state_metrics(state_name)
	var cx_list: Array = st.get("cx", []) as Array
	if not cx_list.is_empty():
		return float(cx_list[0])
	var idle_m: Dictionary = _state_metrics(STATE_IDLE)
	var idle_cx: Array = idle_m.get("cx", []) as Array
	if not idle_cx.is_empty():
		return float(idle_cx[0])
	if _has_fallback:
		return _fallback_anchor.x
	return _cell_size().x * 0.5

func _frame_center_x(state_name: String, frame_idx: int) -> float:
	var st: Dictionary = _state_metrics(state_name)
	var cx_list: Array = st.get("cx", []) as Array
	if frame_idx >= 0 and frame_idx < cx_list.size():
		return float(cx_list[frame_idx])
	if state_name == STATE_IDLE and frame_idx >= 0 and frame_idx < _fallback_idle_cx.size():
		return _fallback_idle_cx[frame_idx]
	return _state_center_x(state_name)

func _apply_stabilized_offset() -> void:
	centered = true
	var tex: Texture2D = texture if texture != null else _sheet_for_state(current_state)
	if tex == null:
		offset = Vector2.ZERO
		return
	var cell: Vector2 = _cell_size()
	var cx: float = _frame_center_x(current_state, current_frame_in_anim) if current_state == STATE_IDLE else _state_center_x(current_state)
	var sign_x: float = -1.0 if flip_h else 1.0
	var off_x: float = -sign_x * (cx - cell.x * 0.5)
	var off_y: float = cell.y * 0.5 - (_ground_y() + _ground_offset())
	offset = Vector2(off_x, off_y)

func _build_fallback_metrics() -> void:
	var ref_tex: Texture2D = _sheet_for_state(STATE_IDLE)
	if ref_tex == null:
		return
	var img: Image = _texture_image(ref_tex)
	if img == null or img.is_empty():
		return
	var cell: Vector2 = Vector2(float(img.get_width()) / float(maxi(1, hframes)), float(img.get_height()) / float(maxi(1, vframes)))
	var cols: int = maxi(1, hframes)
	var rows: int = maxi(1, vframes)
	var first: Vector4 = _scan_frame_bbox(img, 0, 0, int(cell.x), int(cell.y))
	var anchor_cx: float = first.x + first.z * 0.5 if first.z > 0.0 else cell.x * 0.5
	var anchor_bottom: float = first.y + first.w if first.z > 0.0 else cell.y
	var cx_list := PackedFloat32Array()
	for r in range(rows):
		for c in range(cols):
			var b: Vector4 = _scan_frame_bbox(img, c * int(cell.x), r * int(cell.y), int(cell.x), int(cell.y))
			cx_list.append(b.x + b.z * 0.5 if b.z > 0.0 else anchor_cx)
	_fallback_anchor = Vector2(anchor_cx, anchor_bottom)
	_fallback_idle_cx = cx_list
	_has_fallback = true

func _texture_image(tex: Texture2D) -> Image:
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return null
	return img

static func _is_foreground_pixel(c: Color) -> bool:
	# Sheets are baked to RGBA now, but keep tolerating unkeyed magenta so new art
	# dropped in without the offline pass still calibrates correctly.
	if c.a <= 0.12:
		return false
	var magenta_dominance: float = minf(c.r, c.b) - c.g
	if c.r > 0.80 and c.b > 0.80 and c.g < 0.22 and magenta_dominance > 0.60:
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
			if _is_foreground_pixel(img.get_pixel(ox + x, oy + y)):
				if x < min_x: min_x = x
				if x > max_x: max_x = x
				if y < min_y: min_y = y
				if y > max_y: max_y = y
			x += step
		y += step
	if max_x < min_x or max_y < min_y:
		return Vector4(0.0, 0.0, 0.0, 0.0)
	return Vector4(float(min_x), float(min_y), float(max_x - min_x + step), float(max_y - min_y + step))

func _update_sprite_frame() -> void:
	var frames: int = frames_in_state(current_state)
	current_frame_in_anim = clampi(current_frame_in_anim, 0, maxi(0, frames - 1))
	var total_cells: int = maxi(1, hframes * vframes)
	frame = clampi(current_frame_in_anim, 0, total_cells - 1)
	_apply_stabilized_offset()
