shader_type canvas_item;

// Subtle overhead light and grounding shade, applied only to sprite RGB.
// It cannot add texture detail; preserving alpha keeps placement feedback.
void fragment() {
	float upper_light = 1.0 - clamp(UV.y, 0.0, 1.0);
	float light_strength = mix(0.92, 1.075, upper_light);
	COLOR.rgb *= light_strength;
}
