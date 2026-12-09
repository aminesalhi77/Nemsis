extends CanvasLayer
class_name NemsisConfirmDialog

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")

signal confirmed()
signal cancelled()

@onready var center_container: Control = get_node_or_null("CenterContainer") as Control
@onready var message_label: Label = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/MessageLabel") as Label
@onready var yes_button: Button = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/ButtonsRow/YesButton") as Button
@onready var no_button: Button = get_node_or_null("CenterContainer/PanelContainer/VBoxContainer/ButtonsRow/NoButton") as Button

var _on_confirm_cb: Callable

func _ready() -> void:
	name = "ConfirmationDialog"
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	if center_container:
		center_container.theme = UIManagerScript.create_mobile_theme()
		center_container.mouse_filter = Control.MOUSE_FILTER_STOP
	var dimmer: ColorRect = get_node_or_null("Dimmer") as ColorRect
	if dimmer:
		dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	if yes_button:
		yes_button.pressed.connect(_on_yes_pressed)
	if no_button:
		no_button.pressed.connect(_on_no_pressed)
	var dlg_panel: Control = get_node_or_null("CenterContainer/PanelContainer") as Control
	if dlg_panel:
		var relayout_dlg: Callable = func() -> void:
			if not is_instance_valid(dlg_panel):
				return
			var fitted: Vector2 = UIResponsiveScript.fit_panel(dlg_panel, Vector2(440, 230), 14.0)
			var btn_w: float = clampf((fitted.x - 56.0) * 0.5, 118.0, 155.0)
			if yes_button:
				yes_button.custom_minimum_size = Vector2(btn_w, 46.0)
			if no_button:
				no_button.custom_minimum_size = Vector2(btn_w, 46.0)
		relayout_dlg.call()
		get_viewport().size_changed.connect(relayout_dlg)

const DIALOG_SCENE_PATH: String = "res://Scenes/UI/ConfirmationDialog.tscn"

static func prompt(parent_node: Node, message: String, on_yes: Callable) -> void:
	var scene: PackedScene = load(DIALOG_SCENE_PATH) as PackedScene if ResourceLoader.exists(DIALOG_SCENE_PATH) else null
	if not scene or not parent_node:
		if on_yes.is_valid():
			on_yes.call()
		return
	var dlg: NemsisConfirmDialog = scene.instantiate() as NemsisConfirmDialog
	parent_node.add_child(dlg)
	dlg.setup(message, on_yes)

func setup(message: String, on_yes: Callable) -> void:
	_on_confirm_cb = on_yes
	if message_label:
		message_label.text = message

func _on_yes_pressed() -> void:
	var cb: Callable = _on_confirm_cb
	confirmed.emit()
	queue_free()
	if cb.is_valid():
		cb.call()

func _on_no_pressed() -> void:
	cancelled.emit()
	queue_free()
