extends CanvasLayer
class_name LeaderboardUI

const UIManagerScript = preload("res://UIManager.gd")
const UIResponsiveScript = preload("res://Scripts/UI/UIResponsive.gd")

var root_control: Control
var rows_vbox: VBoxContainer

const BOT_COMPETITORS: Array[Dictionary] = [
	{"name": "DarkLord99", "trophies": 1240, "faction": "Umbra"},
	{"name": "PyroQueen", "trophies": 960, "faction": "Pyro"},
	{"name": "AetherBlade_X", "trophies": 680, "faction": "Aether"},
	{"name": "TideBreaker07", "trophies": 410, "faction": "Tide"},
	{"name": "SylvanWarden", "trophies": 195, "faction": "Sylvan"},
	{"name": "MechaValkyrie", "trophies": 85, "faction": "Mecha"}
]

func _ready() -> void:
	layer = 46
	_build_ui()
	hide_leaderboard()

func _build_ui() -> void:
	if root_control:
		return

	root_control = Control.new()
	root_control.name = "RootControl"
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP
	root_control.theme = UIManagerScript.create_mobile_theme()
	add_child(root_control)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.02, 0.03, 0.09, 0.78)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	dimmer.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			hide_leaderboard()
			dimmer.accept_event()
	)
	root_control.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 480)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)
	UIResponsiveScript.fit_panel(panel, Vector2(680, 480), 20.0)
	get_viewport().size_changed.connect(func():
		if is_instance_valid(panel):
			UIResponsiveScript.fit_panel(panel, Vector2(680, 480), 20.0)
	)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 12)
	panel.add_child(outer_vbox)

	var title := Label.new()
	title.text = "🏆 COLOSSEUM ARENA LEADERBOARD 🏆"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("ffd86b"))
	outer_vbox.add_child(title)

	var sub := Label.new()
	sub.text = "Win Arena & PvP Skirmishes to earn Trophies and climb the Sanctuary Rankings!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color("9ef7ff"))
	outer_vbox.add_child(sub)

	rows_vbox = VBoxContainer.new()
	rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_vbox.add_theme_constant_override("separation", 6)

	var lb_scroll := ScrollContainer.new()
	lb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lb_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lb_scroll.add_child(rows_vbox)
	outer_vbox.add_child(lb_scroll)

	var close_btn := Button.new()
	UIManagerScript.style_close_button(close_btn, Vector2(210, 46), "Close Leaderboard")
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(hide_leaderboard)
	outer_vbox.add_child(close_btn)

func show_leaderboard() -> void:
	_build_ui()
	_refresh_rows()
	root_control.visible = true

func hide_leaderboard() -> void:
	if root_control:
		root_control.visible = false

func _refresh_rows() -> void:
	for child in rows_vbox.get_children():
		child.queue_free()

	var player_trophies: int = 100 + (GameManager.total_battles_won * 55) if GameManager else 100
	var player_faction: String = GameManager.selected_faction if GameManager else "Pyro"

	var entries: Array[Dictionary] = []
	for bot in BOT_COMPETITORS:
		entries.append({
			"name": str(bot["name"]),
			"trophies": int(bot["trophies"]),
			"faction": str(bot["faction"]),
			"is_player": false
		})
	entries.append({
		"name": "YOU (Sanctuary Commander)",
		"trophies": player_trophies,
		"faction": player_faction,
		"is_player": true
	})

	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["trophies"]) > int(b["trophies"])
	)

	for idx in range(entries.size()):
		var item: Dictionary = entries[idx]
		var is_p: bool = bool(item["is_player"])

		var row_panel := PanelContainer.new()
		var row_tint: Color = Color(1.18, 1.12, 0.88, 1.0) if is_p else Color.WHITE
		row_panel.add_theme_stylebox_override("panel", UIManagerScript.create_panel_stylebox(14.0, 7.0, row_tint))

		var hb := HBoxContainer.new()
		row_panel.add_child(hb)

		var rank_lbl := Label.new()
		rank_lbl.text = "#%d" % (idx + 1)
		rank_lbl.custom_minimum_size = Vector2(46, 0)
		rank_lbl.add_theme_font_size_override("font_size", 16)
		rank_lbl.add_theme_color_override("font_color", Color("ffd86b") if idx < 3 or is_p else Color.WHITE)
		hb.add_child(rank_lbl)

		var name_lbl := Label.new()
		name_lbl.text = "%s  [%s]" % [str(item["name"]), str(item["faction"])]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", Color("fff3a8") if is_p else Color("e9f2ff"))
		hb.add_child(name_lbl)

		var tr_lbl := Label.new()
		tr_lbl.text = "🏆 %d Trophies" % int(item["trophies"])
		tr_lbl.add_theme_font_size_override("font_size", 16)
		tr_lbl.add_theme_color_override("font_color", Color("7dff9b") if is_p else Color("ffd257"))
		hb.add_child(tr_lbl)

		rows_vbox.add_child(row_panel)

func _unhandled_input(event: InputEvent) -> void:
	if root_control and root_control.visible and event.is_action_pressed("ui_cancel"):
		hide_leaderboard()
		get_viewport().set_input_as_handled()
