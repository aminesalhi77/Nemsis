shader_type canvas_item;
render_mode blend_add, unshaded;

// Warm ground glow for Terra's Faultline Slam. The field spans the wave from the
// Terra's home point to past the target. Only the cracked ground behind the front
// glows. Everything is in field UV, so the wrapper mirrors the node for facing.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_seconds = 0.0;
// Fraction of the field width where the wave starts (its home point).
uniform float start_fraction = 0.0;
// Fraction of the field width where the wave front is now.
uniform float front_fraction = 0.0;

void fragment() {
	float across = UV.y - 0.5;
	// Narrow band along the ground line.
	float band = exp(-pow(across * 9.0, 2.0));
	// Glow runs from the start to the front, and fades over the last stretch.
	float behind = step(start_fraction, UV.x) * (1.0 - smoothstep(front_fraction - 0.12, front_fraction, UV.x));
	// Flicker that moves along the cracks.
	float flicker = 0.85 + 0.15 * sin(UV.x * 40.0 - time_seconds * 9.0);
	float glow = band * behind * flicker * intensity;
	COLOR = vec4(vec3(1.0, 0.72, 0.38), glow * 0.8);
}
