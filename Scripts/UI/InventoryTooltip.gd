extends PanelContainer
## Instantiated by Godot for an inventory button's actual tooltip, not on hover.
## Text remains the button's own tooltip and the accent never handles input.
var tooltip_text_value: String = ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("182435")
	panel_style.border_color = Color("bd9b64")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(5)
	panel_style.set_content_margin_all(10.0)
	add_theme_stylebox_override("panel", panel_style)
	var label := Label.new()
	label.text = tooltip_text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Color("f3e4c7"))
	add_child(label)
	preload("res://Scripts/UI/VFXOneShot.gd").screen_accent(label, "inventory", 1)
