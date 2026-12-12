shader_type canvas_item;

// A quiet top-to-bottom light; COLOR already includes the sprite texture and
// node modulation. Modify RGB only, so texture and placement alpha are kept.
void fragment() {
	float upper_light = 1.0 - clamp(UV.y, 0.0, 1.0);
	float light_strength = mix(0.94, 1.045, upper_light);
	COLOR.rgb *= light_strength;
}
