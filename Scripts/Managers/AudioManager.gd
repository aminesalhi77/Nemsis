extends Node

const SAMPLE_RATE: int = 22050
const SETTINGS_CFG_PATH: String = "user://settings.cfg"

@export var sfx_enabled: bool = true
@export var bgm_enabled: bool = true
@export var sfx_volume_db: float = -6.0
@export var bgm_volume_db: float = -16.0

@export var custom_bgm_stream: AudioStream
@export var custom_click_stream: AudioStream
@export var custom_place_stream: AudioStream
@export var custom_attack_stream: AudioStream
@export var custom_ultimate_stream: AudioStream
@export var custom_victory_stream: AudioStream
@export var custom_roar_stream: AudioStream

var bgm_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cache: Dictionary = {}
var _pool_idx: int = 0

var master_volume_linear: float = 0.85
var sfx_volume_linear: float = 0.85
var muted: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_sfx_bus()
	load_audio_settings()

	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGMPlayer"
	bgm_player.bus = "Master"
	bgm_player.volume_db = bgm_volume_db
	add_child(bgm_player)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.bus = "SFX"
		p.volume_db = sfx_volume_db
		add_child(p)
		sfx_players.append(p)

	_build_procedural_soundbank()
	if bgm_enabled:
		play_bgm()

	# Global Universal Button SFX & Hover Scale (1.05x -> 1.0x) hook!
	get_tree().node_added.connect(_on_tree_node_added)
	_hook_existing_buttons(get_tree().root)

func _ensure_sfx_bus() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")

func set_master_volume_linear(val: float, persist: bool = true) -> void:
	master_volume_linear = clampf(val, 0.0, 1.0)
	var db: float = linear_to_db(maxf(0.0001, master_volume_linear))
	AudioServer.set_bus_volume_db(0, db)
	AudioServer.set_bus_mute(0, master_volume_linear <= 0.001)
	if persist:
		save_audio_settings()

func set_sfx_volume_linear(val: float, persist: bool = true) -> void:
	sfx_volume_linear = clampf(val, 0.0, 1.0)
	_ensure_sfx_bus()
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		var db: float = linear_to_db(maxf(0.0001, sfx_volume_linear))
		AudioServer.set_bus_volume_db(sfx_idx, db)
		AudioServer.set_bus_mute(sfx_idx, sfx_volume_linear <= 0.001)
	if persist:
		save_audio_settings()

func save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume_linear)
	cfg.set_value("audio", "sfx_volume", sfx_volume_linear)
	cfg.set_value("audio", "muted", muted)
	cfg.save(SETTINGS_CFG_PATH)

func load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_CFG_PATH) == OK:
		master_volume_linear = float(cfg.get_value("audio", "master_volume", 0.85))
		sfx_volume_linear = float(cfg.get_value("audio", "sfx_volume", 0.85))
		muted = bool(cfg.get_value("audio", "muted", false))
	set_master_volume_linear(master_volume_linear, false)
	set_sfx_volume_linear(sfx_volume_linear, false)
	if muted:
		set_muted(true)

func _hook_existing_buttons(root_node: Node) -> void:
	if not root_node:
		return
	if root_node is BaseButton:
		_bind_universal_button_polish(root_node as BaseButton)
	for child in root_node.get_children():
		_hook_existing_buttons(child)

func _on_tree_node_added(node: Node) -> void:
	if node is BaseButton:
		_bind_universal_button_polish(node as BaseButton)

func _bind_universal_button_polish(btn: BaseButton) -> void:
	if not btn or btn.has_meta("_nemsis_polished"):
		return
	btn.set_meta("_nemsis_polished", true)

	btn.pressed.connect(func():
		play_click()
	)
	btn.mouse_entered.connect(func():
		if not is_instance_valid(btn) or btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		if not is_instance_valid(btn):
			return
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)

func _build_procedural_soundbank() -> void:
	_sfx_cache["button_click"] = custom_click_stream if custom_click_stream else _generate_tone_wav(740.0, 980.0, 0.055, 0.40)
	_sfx_cache["building_place"] = custom_place_stream if custom_place_stream else _generate_tone_wav(220.0, 440.0, 0.14, 0.55)
	_sfx_cache["gold_collect"] = _generate_tone_wav(587.33, 1174.66, 0.16, 0.50)
	_sfx_cache["combat_attack"] = custom_attack_stream if custom_attack_stream else _generate_tone_wav(310.0, 110.0, 0.11, 0.60)
	_sfx_cache["combat_ultimate"] = custom_ultimate_stream if custom_ultimate_stream else _generate_tone_wav(260.0, 880.0, 0.30, 0.65)
	_sfx_cache["victory"] = custom_victory_stream if custom_victory_stream else _generate_tone_wav(440.0, 880.0, 0.35, 0.55)
	_sfx_cache["error"] = _generate_tone_wav(190.0, 130.0, 0.14, 0.50)
	# Monster vocalisations. Low, slightly detuned sweeps: a roar for flex/taunt
	# beats, a shorter growl for the hit reaction.
	_sfx_cache["roar"] = custom_roar_stream if custom_roar_stream else _generate_growl_wav(150.0, 62.0, 0.55, 0.62, 5.0)
	_sfx_cache["hurt"] = _generate_growl_wav(240.0, 120.0, 0.22, 0.50, 9.0)

func play_sfx(sfx_name: String) -> void:
	if not sfx_enabled or sfx_players.is_empty():
		return
	var stream: AudioStream = _sfx_cache.get(sfx_name, _sfx_cache.get("button_click", null))
	if not stream:
		return

	var player: AudioStreamPlayer = sfx_players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % sfx_players.size()
	player.volume_db = sfx_volume_db
	player.stream = stream
	player.play()

func play_click() -> void:
	play_sfx("button_click")

func play_button_click() -> void:
	play_click()

func play_building_place() -> void:
	play_sfx("building_place")

func play_combat_attack(is_ultimate: bool = false) -> void:
	play_sfx("combat_ultimate" if is_ultimate else "combat_attack")

func play_bgm() -> void:
	if not bgm_enabled or not bgm_player:
		return
	if custom_bgm_stream:
		bgm_player.stream = custom_bgm_stream
	elif not bgm_player.stream:
		bgm_player.stream = _generate_ambient_loop_wav(4.0)
	if not bgm_player.playing:
		bgm_player.play()

func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		AudioServer.set_bus_mute(sfx_idx, muted)
	if muted and bgm_player:
		bgm_player.stop()
	elif not muted:
		play_bgm()

func is_muted() -> bool:
	return muted

func _generate_tone_wav(freq_start: float, freq_end: float, duration_sec: float, amp: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false

	var sample_count: int = maxi(1, int(float(SAMPLE_RATE) * duration_sec))
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	var phase: float = 0.0
	for i in range(sample_count):
		var t: float = float(i) / float(sample_count)
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env: float = sin(t * PI)
		var sample_f: float = sin(phase) * amp * env
		var pcm16: int = clampi(int(sample_f * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, pcm16)

	wav.data = bytes
	return wav

## Low, gnarly vocal sweep: a detuned two-oscillator tone with a slower envelope
## than _generate_tone_wav, used for monster roars/growls. Cheap enough to build
## once at startup (a few hundred KB of PCM).
func _generate_growl_wav(freq_start: float, freq_end: float, duration_sec: float, amp: float, wobble_hz: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false

	var sample_count: int = maxi(1, int(float(SAMPLE_RATE) * duration_sec))
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	var phase_a: float = 0.0
	var phase_b: float = 0.0
	for i in range(sample_count):
		var t: float = float(i) / float(sample_count)
		var freq: float = lerpf(freq_start, freq_end, t)
		var wobble: float = 1.0 + 0.06 * sin(t * TAU * wobble_hz)
		phase_a += (TAU * freq * wobble) / float(SAMPLE_RATE)
		phase_b += (TAU * freq * 1.5 * wobble) / float(SAMPLE_RATE)
		var env: float = sin(t * PI)
		env = env * env
		var sample_f: float = (sin(phase_a) * 0.72 + sin(phase_b) * 0.28) * amp * env
		var pcm16: int = clampi(int(sample_f * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, pcm16)

	wav.data = bytes
	return wav

func _generate_ambient_loop_wav(duration_sec: float) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD

	var sample_count: int = int(float(SAMPLE_RATE) * duration_sec)
	wav.loop_begin = 0
	wav.loop_end = sample_count

	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)

	var f1: float = 110.0
	var f2: float = 165.0
	var f3: float = 261.5
	for i in range(sample_count):
		var sec: float = float(i) / float(SAMPLE_RATE)
		var lfo: float = 0.75 + 0.25 * sin(TAU * sec / duration_sec)
		var wave: float = (sin(TAU * f1 * sec) * 0.45 + sin(TAU * f2 * sec) * 0.35 + sin(TAU * f3 * sec) * 0.20) * 0.18 * lfo
		var pcm16: int = clampi(int(wave * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, pcm16)

	wav.data = bytes
	return wav
