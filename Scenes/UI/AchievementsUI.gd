extends CanvasLayer
class_name AchievementsUI

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")

var backdrop: ColorRect
var panel: PanelContainer
var summary_lbl: Label
var list_vbox: VBoxContainer

func _ready() -> void:
	var ui_theme: Theme = UIManagerScript.create_mobile_theme()

	backdrop = ColorRect.new()
	backdrop.color = Color(0.02, 0.04, 0.12, 0.68)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_panel()
			backdrop.accept_event()
	)
	add_child(backdrop)

	panel = PanelContainer.new()
	panel.theme = ui_theme
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UIResponsiveScript.fit_panel(panel, Vector2(660, 510), 18.0)
	get_viewport().size_changed.connect(func():
		if panel:
			UIResponsiveScript.fit_panel(panel, Vector2(660, 510), 18.0)
	)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	var title := Label.new()
	title.text = "Empire Achievements (+1% Permanent Gold Buff Each)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color("ffd86b"))
	hdr.add_child(title)

	var close_btn := Button.new()
	UIManagerScript.style_close_button(close_btn, Vector2(38, 38))
	close_btn.tooltip_text = "Close Achievements"
	close_btn.pressed.connect(close_panel)
	hdr.add_child(close_btn)

	summary_lbl = Label.new()
	summary_lbl.add_theme_color_override("font_color", Color("7dff9b"))
	vbox.add_child(summary_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	list_vbox = VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(list_vbox)

	if AchievementManager:
		AchievementManager.achievements_updated.connect(_refresh)
		AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)

	backdrop.hide()
	panel.hide()

func open_panel() -> void:
	if AudioManager:
		AudioManager.play_button_click()
	_refresh()
	backdrop.show()
	panel.show()

func close_panel() -> void:
	backdrop.hide()
	panel.hide()

func _unhandled_input(event: InputEvent) -> void:
	if panel and panel.visible and event.is_action_pressed("ui_cancel"):
		close_panel()
		get_viewport().set_input_as_handled()

func _refresh() -> void:
	for child in list_vbox.get_children():
		child.queue_free()

	if not AchievementManager:
		return

	var bonus_pct: int = int(round(AchievementManager.get_permanent_gold_bonus_ratio() * 100.0))
	summary_lbl.text = "Completed: %d / %d  |  Permanent Gold Buff: +%d%%" % [
		AchievementManager.get_unlocked_count(),
		AchievementManager.achievements.size(),
		bonus_pct
	]

	for ach in AchievementManager.achievements:
		var unlocked: bool = bool(ach.get("unlocked", false))
		var stat_key: String = str(ach.get("stat", ""))
		var cur: int = int(AchievementManager.stats_progress.get(stat_key, 0))
		var targ: int = int(ach.get("target", 1))

		var row := PanelContainer.new()
		var row_tint: Color = Color(0.85, 1.15, 0.90, 1.0) if unlocked else Color.WHITE
		row.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(12.0, 8.0, row_tint))

		var lbl := Label.new()
		var status_tag: String = "[UNLOCKED]" if unlocked else "[%d / %d]" % [mini(cur, targ), targ]
		lbl.text = "%s %s — %s" % [status_tag, str(ach.get("title", "")), str(ach.get("desc", ""))]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_color_override("font_color", Color("8ef5a2") if unlocked else Color("dbe6f7"))
		row.add_child(lbl)
		list_vbox.add_child(row)

# Only a real newly unlocked achievement while this panel is visible receives
# the presentation cue; opening the list does not replay past unlocks.
func _on_achievement_unlocked(_achievement: Dictionary) -> void:
	if is_instance_valid(panel) and panel.visible and is_instance_valid(backdrop):
		preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(backdrop, "progression", 1)
