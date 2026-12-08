shader_type canvas_item;

uniform float black_threshold : hint_range(0.0, 0.35) = 0.0;
uniform float softness : hint_range(0.001, 0.25) = 0.001;
uniform vec3 chroma_key_color : source_color = vec3(1.0, 0.0, 1.0);
uniform float chroma_tolerance : hint_range(0.0, 0.85) = 0.42;
uniform float chroma_softness : hint_range(0.005, 0.35) = 0.12;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);

	// 1. Chroma-key out pure Magenta (#FF00FF) backgrounds cleanly while preserving
	//    100% of thick solid black outlines and dark armor/rock shadows!
	float dist_magenta = distance(tex.rgb, chroma_key_color);
	float magenta_dominance = min(tex.r, tex.b) - tex.g;
	float key_mask = smoothstep(chroma_tolerance, chroma_tolerance + chroma_softness, dist_magenta);
	if (magenta_dominance > 0.55 && tex.g < 0.28) {
		key_mask = min(key_mask, smoothstep(0.72, 0.55, magenta_dominance));
	}

	// 2. Despill slight magenta edge fringe on anti-aliased black outlines
	if (key_mask < 0.98 && magenta_dominance > 0.25) {
		float despill = (1.0 - key_mask) * 0.85;
		float neutral = tex.g;
		tex.r = mix(tex.r, neutral, despill);
		tex.b = mix(tex.b, neutral, despill);
	}

	tex.a *= key_mask;
	COLOR = tex * COLOR;
}
