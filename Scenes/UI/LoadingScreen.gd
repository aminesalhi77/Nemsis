extends CanvasLayer
class_name LoadingScreen

@onready var root_control: Control = $RootControl
@onready var portal_bg: TextureRect = $RootControl/Background
@onready var status_label: Label = $RootControl/BottomCenter/StatusLabel

var _pulse: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 130
	if root_control:
		root_control.modulate.a = 0.0

func _process(delta: float) -> void:
	_pulse += delta * 2.5
	if portal_bg:
		portal_bg.pivot_offset = portal_bg.size * 0.5
		var s: float = 1.03 + sin(_pulse) * 0.025
		portal_bg.scale = Vector2(s, s)

func play_transition(loading_text: String, mid_switch_callback: Callable) -> void:
	if status_label:
		status_label.text = loading_text

	var fade_in: Tween = create_tween()
	fade_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_in.tween_property(root_control, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await fade_in.finished

	# Hold arcane portal loading screen for 1.0 second before switching & fading out
	await get_tree().create_timer(1.0, true).timeout

	if mid_switch_callback.is_valid():
		mid_switch_callback.call()

	await get_tree().process_frame

	var fade_out: Tween = create_tween()
	fade_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade_out.tween_property(root_control, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fade_out.finished
	queue_free()
