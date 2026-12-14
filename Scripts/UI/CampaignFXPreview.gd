extends Control
## Standalone visual review scene. Not part of campaign progression.
const Effects = preload("res://Scripts/UI/CampaignArenaFX.gd")

func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color("0b111d")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 24)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)
	var title := Label.new()
	title.text = "ARENA I · EFFECTS REVIEW"
	title.add_theme_font_size_override("font_size", 24)
	root.add_child(title)
	var description := Label.new()
	description.text = "Visual-only preview: ambient embers, level ring, boss ring and fight-button glint."
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(description)
	var cards := HBoxContainer.new()
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 14)
	root.add_child(cards)
	for index in range(4):
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var box := StyleBoxFlat.new()
		box.bg_color = Color("182438")
		box.border_color = Color("9b7647")
		box.set_border_width_all(2)
		box.set_corner_radius_all(10)
		panel.add_theme_stylebox_override("panel", box)
		cards.add_child(panel)
		var area := Control.new()
		panel.add_child(area)
		var label := Label.new()
		label.text = ["AMBIENT", "LEVEL  4", "BOSS  5", "FIGHT"][index]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 18)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		area.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var fx := Effects.new()
		fx.effect = index
		if index == 2:
			fx.ember_color = Color("ff4533")
		area.add_child(fx)
		fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
