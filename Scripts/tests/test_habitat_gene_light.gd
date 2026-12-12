extends SceneTree
## Isolated effect contract test; parsing is not Godot execution.
const Effect = preload("res://Scripts/World/HabitatGeneLight.gd")
const Rules = preload("res://Scripts/World/MutantHabitatRules.gd")

func _initialize() -> void:
	for gene in Rules.GENES:
		assert(Effect.GLYPHS.has(gene))
		assert(Effect.COLORS.has(gene))
		var texture: Texture2D = Effect.GLYPHS[gene]
		assert(texture != null and texture.get_width() > 0 and texture.get_height() > 0)
	var effect = Effect.new()
	root.add_child(effect)
	effect.gene = "Terra"
	effect._process(0.25)
	assert(effect._elapsed > 0.0)
	effect.gene = "unsupported"
	effect._draw() # Unknown genes fail closed instead of showing a wrong glyph.
	effect.queue_free()
	print("Habitat gene light contract passed")
	quit()
