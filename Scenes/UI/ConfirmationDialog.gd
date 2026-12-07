extends CanvasLayer
class_name NemsisConfirmDialog

signal confirmed()
signal cancelled()

@onready var message_label: Label = $CenterContainer/PanelContainer/VBoxContainer/MessageLabel
@onready var yes_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ButtonsRow/YesButton
@onready var no_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ButtonsRow/NoButton

var _on_confirm_cb: Callable

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	if yes_button:
		yes_button.pressed.connect(_on_yes_pressed)
	if no_button:
		no_button.pressed.connect(_on_no_pressed)

static func prompt(parent_node: Node, message: String, on_yes: Callable) -> void:
	var scene: PackedScene = load("res://Scenes/UI/ConfirmationDialog.tscn") as PackedScene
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
