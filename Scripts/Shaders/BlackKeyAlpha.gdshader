shader_type canvas_item;

uniform float black_threshold : hint_range(0.0, 0.35) = 0.0;
uniform float softness : hint_range(0.001, 0.25) = 0.001;

void fragment() {
	// All game sprites, props, and icons now store true native RGBA transparency on disk,
	// so dark/black pixels inside character bodies, armor, and stone frames remain 100% intact!
	vec4 tex = texture(TEXTURE, UV);
	COLOR = tex * COLOR;
}
