extends Node2D
## Optional visual-only habitat effect. Not yet attached to any game scene.
## The parent must align this node's origin with the center of the pipe and
## choose its z-order relative to the platform and displayed mutant rigs.
## No textures or alpha masks are modified; no global post-processing required.

const GLYPHS := {
	"Pyro": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Pyro.png"),
	"Terra": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Terra.png"),
	"Aqua": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Aqua.png"),
	"Mecha": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Mecha.png"),
	"Aether": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Aether.png"),
	"Umbra": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Umbra.png"),
	"Prism": preload("res://Assets/UI/ReferenceSkin/Gene_Glyph_Prism.png"),
}
# Provisional palette matching the game's gene UI. Adjust after visual review.
const COLORS := {
	"Pyro": Color("ff5522"), "Terra": Color("55b848"),
	"Aqua": Color("1e90ff"), "Mecha": Color("5cc8d7"),
	"Aether": Color("ffd86b"), "Umbra": Color("9b4dff"),
	"Prism": Color("ff66c4"),
}

@export_enum("Pyro", "Terra", "Aqua", "Mecha", "Aether", "Umbra", "Prism") var gene: String = "Pyro"
@export_range(8.0, 160.0, 1.0) var glyph_size: float = 34.0
@export_range(12.0, 240.0, 1.0) var hover_height: float = 62.0
@export_range(4.0, 80.0, 1.0) var beam_width: float = 18.0
@export_range(1.0, 60.0, 1.0) var refresh_fps: float = 24.0

var _elapsed: float = 0.0
var _redraw_elapsed: float = 0.0

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	# Keep phases bounded even after long sessions; no nodes/particles spawned.
	_elapsed = fposmod(_elapsed + maxf(0.0, delta), 120.0 * PI)
	_redraw_elapsed += maxf(0.0, delta)
	var interval := 1.0 / maxf(1.0, refresh_fps)
	if _redraw_elapsed >= interval:
		_redraw_elapsed = fmod(_redraw_elapsed, interval)
		queue_redraw()

func _draw() -> void:
	if not GLYPHS.has(gene) or not COLORS.has(gene):
		return
	var tint: Color = COLORS[gene]
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 1.2)
	var bob: float = sin(_elapsed * 1.0) * 2.0
	var logo_pos := Vector2(0.0, -hover_height + bob)
	var radius: float = glyph_size * 0.5
	# Translucent tapered beam: animated in code, never part of the sprite.
	var beam := PackedVector2Array([
		Vector2(-beam_width * 0.5, 0), Vector2(beam_width * 0.5, 0),
		logo_pos + Vector2(beam_width * 0.28, radius * 0.8),
		logo_pos + Vector2(-beam_width * 0.28, radius * 0.8),
	])
	draw_colored_polygon(beam, Color(tint.r, tint.g, tint.b, 0.07 + 0.035 * pulse))
	draw_circle(Vector2.ZERO, beam_width * 0.55, Color(tint.r, tint.g, tint.b, 0.12 + 0.06 * pulse))
	# Three soft translucent halos, followed by the game's original glyph.
	for layer in range(3, 0, -1):
		var halo_radius: float = radius * (1.15 + float(layer) * 0.25)
		var opacity: float = (0.025 + 0.012 * pulse) * float(4 - layer)
		draw_circle(logo_pos, halo_radius, Color(tint.r, tint.g, tint.b, opacity))
	var glyph: Texture2D = GLYPHS[gene]
	draw_texture_rect(glyph, Rect2(logo_pos - Vector2.ONE * radius, Vector2.ONE * glyph_size), false)
	# Three inexpensive, slowly rising specks inside the beam.
	for index in range(3):
		var progress: float = fposmod(_elapsed * 0.24 + float(index) / 3.0, 1.0)
		var x: float = sin(_elapsed * 0.8 + float(index) * 2.1) * beam_width * 0.16
		var p := Vector2(x, lerpf(0.0, logo_pos.y + radius, progress))
		var fade: float = sin(progress * PI)
		draw_circle(p, 1.0, Color(tint.r, tint.g, tint.b, 0.5 * fade))
