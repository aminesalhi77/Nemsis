extends CanvasLayer
class_name LoadingScreen

const UIManagerScript = preload("res://UIManager.gd")

@onready var root_control: Control = get_node_or_null("RootControl") as Control
@onready var portal_bg: TextureRect = get_node_or_null("RootControl/Background") as TextureRect

const LOADING_BG_PATH: String = "res://Assets/UI/Theme/Loading_BG.png"
const LOADING_BG_FALLBACK: String = "res://Assets/UI/Theme/MutantCodex_BG.png"
@onready var status_label: Label = get_node_or_null("RootControl/BottomCenter/StatusLabel") as Label

var _pulse: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 130
	if root_control:
		root_control.theme = UIManagerScript.create_mobile_theme()
		root_control.mouse_filter = Control.MOUSE_FILTER_STOP
		root_control.modulate.a = 0.0

func _process(delta: float) -> void:
	_pulse += delta * 2.5
	if portal_bg:
		# Dedicated loading vista (not the menu art), still aspect-covered on any
		# screen size, with the codex hall as a fallback if it failed to import.
		portal_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		for path in [LOADING_BG_PATH, LOADING_BG_FALLBACK]:
			if ResourceLoader.exists(path):
				var tex: Texture2D = load(path) as Texture2D
				if tex:
					portal_bg.texture = tex
					break
		portal_bg.pivot_offset = portal_bg.size * 0.5
		var s: float = 1.03 + sin(_pulse) * 0.025
		portal_bg.scale = Vector2(s, s)

func play_transition(loading_text: String, mid_switch_callback: Callable) -> void:
	if status_label:
		status_label.text = loading_text

	if root_control:
		var fade_in: Tween = create_tween()
		fade_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade_in.tween_property(root_control, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await fade_in.finished

	# Hold arcane portal loading screen for 1.0 second before switching & fading out
	await get_tree().create_timer(1.0, true).timeout

	if mid_switch_callback.is_valid():
		mid_switch_callback.call()

	await get_tree().process_frame

	if root_control:
		var fade_out: Tween = create_tween()
		fade_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade_out.tween_property(root_control, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await fade_out.finished
	queue_free()
