extends CanvasLayer
class_name LoadingScreen

## Full-screen transition curtain used between every scene change.
##
## It must never be able to hang the game, so three guarantees are enforced here:
##  * `Engine.time_scale` is forced back to 1.0 on entry. Combat uses hit-stop
##    (`time_scale = 0.0`) and a stuck hit-stop would freeze every `await` on a
##    scaled timer, including this screen's own.
##  * Every wait is a WALL-CLOCK timer (`ignore_time_scale`), so a stray hit-stop
##    or `get_tree().paused` elsewhere cannot stall the transition.
##  * The switch itself runs under a safety timeout. If the callback throws or
##    the new scene fails to come up, the curtain still lifts instead of leaving
##    the player staring at the loading art forever.

const UIManagerScript = preload("res://UIManager.gd")

## How long the curtain holds before the swap (wall-clock seconds).
const HOLD_TIME: float = 1.0
## Upper bound for the scene switch. Generous: it covers instantiation + ready.
const SWITCH_TIMEOUT: float = 6.0

@onready var root_control: Control = get_node_or_null("RootControl") as Control
@onready var portal_bg: TextureRect = get_node_or_null("RootControl/Background") as TextureRect
@onready var status_label: Label = get_node_or_null("RootControl/BottomCenter/StatusLabel") as Label

var _pulse: float = 0.0
var _switching: bool = false
var _switch_finished: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 130
	if root_control:
		root_control.theme = UIManagerScript.create_mobile_theme()
		root_control.mouse_filter = Control.MOUSE_FILTER_STOP
		root_control.modulate.a = 0.0
		# Confine the loading cue to the status area, away from the portal art.
		var fx: Control = preload("res://Scripts/UI/VFXAmbientStudy.gd").new()
		fx.name = "LibraryLoadingAccent"
		fx.set("style", 8)
		fx.set("loop_animation", true)
		fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fx.modulate.a = 0.35
		root_control.add_child(fx)
		fx.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		fx.offset_left = -100.0
		fx.offset_right = 100.0
		fx.offset_top = -180.0
		fx.offset_bottom = -100.0

func _process(delta: float) -> void:
	_pulse += delta * 2.5
	if portal_bg:
		portal_bg.pivot_offset = portal_bg.size * 0.5
		var s: float = 1.03 + sin(_pulse) * 0.025
		portal_bg.scale = Vector2(s, s)

func play_transition(loading_text: String, mid_switch_callback: Callable) -> void:
	# A previous combat may have left hit-stop mid-flight. Restoring the scale
	# before anything is awaited is what keeps this screen's own waits honest.
	Engine.time_scale = 1.0

	if status_label:
		status_label.text = loading_text

	if root_control:
		var fade_in: Tween = create_tween()
		fade_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade_in.tween_property(root_control, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await fade_in.finished

	# Wall-clock wait: `process_always` + ignore_time_scale means neither a paused
	# tree nor a frozen time_scale can stretch this into an eternity.
	await _wallclock(HOLD_TIME)

	if mid_switch_callback.is_valid() and not _switching:
		_switching = true
		var switch_coroutine: Callable = func() -> void:
			mid_switch_callback.call()
			_switch_finished = true
		# Start the switch, then give it a bounded window to complete.
		switch_coroutine.call()
		if not _switch_finished:
			await _wallclock(SWITCH_TIMEOUT)
		if not _switch_finished:
			push_warning("LoadingScreen: scene switch exceeded %.1fs; lifting the curtain anyway." % SWITCH_TIMEOUT)

	# Let the new scene's first frame land before removing the curtain.
	await get_tree().process_frame

	Engine.time_scale = 1.0

	if root_control:
		var fade_out: Tween = create_tween()
		fade_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade_out.tween_property(root_control, "modulate:a", 0.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await fade_out.finished
	queue_free()

## Await that ignores `Engine.time_scale` and runs while the tree is paused.
func _wallclock(seconds: float) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	await tree.create_timer(maxf(0.0, seconds), true, false, true).timeout
