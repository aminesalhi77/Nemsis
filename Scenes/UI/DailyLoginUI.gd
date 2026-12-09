extends CanvasLayer
class_name DailyLoginUI

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")

var backdrop: ColorRect
var panel: PanelContainer
var streak_lbl: Label
var reward_lbl: Label
var claim_btn: Button

func _ready() -> void:
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()

	backdrop = ColorRect.new()
	backdrop.color = Color(0.02, 0.04, 0.12, 0.72)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	panel = PanelContainer.new()
	panel.theme = ui_theme
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UIResponsiveScript.fit_panel(panel, Vector2(480, 310), 18.0)
	get_viewport().size_changed.connect(func():
		if panel:
			UIResponsiveScript.fit_panel(panel, Vector2(480, 310), 18.0)
	)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "DAILY SANCTUARY REWARD!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("ffd86b"))
	vbox.add_child(title)

	streak_lbl = Label.new()
	streak_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	streak_lbl.add_theme_font_size_override("font_size", 17)
	streak_lbl.add_theme_color_override("font_color", Color("7fe8ff"))
	vbox.add_child(streak_lbl)

	reward_lbl = Label.new()
	reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_lbl.add_theme_font_size_override("font_size", 20)
	reward_lbl.add_theme_color_override("font_color", Color("7dff9b"))
	vbox.add_child(reward_lbl)

	claim_btn = Button.new()
	claim_btn.text = "Claim Daily Tribute!"
	claim_btn.custom_minimum_size = Vector2(220, 48)
	claim_btn.pressed.connect(_on_claim_pressed)
	vbox.add_child(claim_btn)

	GameManager.daily_login_available.connect(func(_s: int, _g: int, _gm: int): _check_and_show())
	_check_and_show()

func _check_and_show() -> void:
	if GameManager.pending_daily_reward.is_empty():
		backdrop.hide()
		panel.hide()
		return

	var rw: Dictionary = GameManager.pending_daily_reward
	streak_lbl.text = "Consecutive Login Streak: Day %d" % int(rw.get("streak", 1))
	reward_lbl.text = "+%d Gold   &   +%d Gems" % [int(rw.get("gold", 500)), int(rw.get("gems", 5))]
	backdrop.show()
	panel.show()

func _on_claim_pressed() -> void:
	GameManager.claim_daily_login()
	if AudioManager:
		AudioManager.play_sfx("victory")
	backdrop.hide()
	panel.hide()
