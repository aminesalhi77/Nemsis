shader_type canvas_item;

uniform float black_threshold : hint_range(0.0, 0.35) = 0.06;
uniform float softness : hint_range(0.001, 0.25) = 0.08;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float max_ch = max(tex.r, max(tex.g, tex.b));
	float alpha_mask = smoothstep(black_threshold, black_threshold + softness, max_ch);
	COLOR = vec4(tex.rgb * COLOR.rgb, tex.a * alpha_mask * COLOR.a);
}
