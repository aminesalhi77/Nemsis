shader_type canvas_item;
render_mode unshaded, blend_mix;

// A subtle spatial smear of a presentation-only duplicate, not a gameplay hit.
uniform vec2 blur_uv = vec2(0.004, 0.0);
void fragment() {
	vec4 c = texture(TEXTURE, UV) * 0.50;
	c += texture(TEXTURE, UV - blur_uv) * 0.30;
	c += texture(TEXTURE, UV - blur_uv * 2.0) * 0.20;
	COLOR = c * COLOR;
}
