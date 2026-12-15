extends Button
## Only replaces this button's real Godot tooltip with the same text and a
## bounded decorative reveal. The built-in tooltip delay and input stay intact.
const Tooltip = preload("res://Scripts/UI/InventoryTooltip.gd")

func _make_custom_tooltip(for_text: String) -> Object:
	var tooltip: Control = Tooltip.new()
	tooltip.set("tooltip_text_value", for_text)
	return tooltip
