extends Node

const SAMPLE_RATE: int = 22050

@export var sfx_enabled: bool = true
@export var bgm_enabled: bool = true
@export var sfx_volume_db: float = -6.0
@export var bgm_volume_db: float = -16.0

# Optional Inspector-assignable overrides if you import .wav/.ogg files later
@export var custom_bgm_stream: AudioStream
@export var custom_click_stream: AudioStream
@export var custom_place_stream: AudioStream
@export var custom_attack_stream: AudioStream
@export var custom_ultimate_stream: AudioStream
@export var custom_victory_stream: AudioStream

var bgm_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cache: Dictionary = {}
var _pool_idx: int = 0

func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGMPlayer"
	bgm_player.volume_db = bgm_volume_db
	add_child(bgm_player)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.volume_db = sfx_volume_db
		add_child(p)
		sfx_players.append(p)

	_build_procedural_soundbank()
	if bgm_enabled:
		play_bgm()

func _build_procedural_soundbank() -> void:
	_sfx_cache["button_click"] = custom_click_stream if custom_click_stream else _generate_tone_wav(740.0, 980.0, 0.06, 0.45)
	_sfx_cache["building_place"] = custom_place_stream if custom_place_stream else _generate_tone_wav(220.0, 440.0, 0.14, 0.55)
	_sfx_cache["gold_collect"] = _generate_tone_wav(587.33, 1174.66, 0.16, 0.50)
	_sfx_cache["combat_attack"] = custom_attack_stream if custom_attack_stream else _generate_tone_wav(310.0, 110.0, 0.11, 0.60)
	_sfx_cache["combat_ultimate"] = custom_ultimate_stream if custom_ultimate_stream else _generate_tone_wav(260.0, 880.0, 0.30, 0.65)
	_sfx_cache["victory"] = custom_victory_stream if custom_victory_stream else _generate_tone_wav(440.0, 880.0, 0.35, 0.55)
	_sfx_cache["error"] = _generate_tone_wav(190.0, 130.0, 0.14, 0.50)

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

func play_button_click() -> void:
	play_sfx("button_click")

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

func set_muted(muted: bool) -> void:
	sfx_enabled = not muted
	bgm_enabled = not muted
	if muted and bgm_player:
		bgm_player.stop()
	elif not muted:
		play_bgm()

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
		var env: float = sin(t * PI) # smooth attack & decay envelope
		var sample_f: float = sin(phase) * amp * env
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

	# Warm sci-fi / arcane pad chord (A2 + E3 + C4) with seamless integer cycle count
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
