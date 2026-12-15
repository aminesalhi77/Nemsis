shader_type canvas_item;
render_mode blend_mix, unshaded;

// Dark crimson-black hellsurge for Umbra's Abyssal Maw. The band runs from the mouth to the
// surge head, in mouth space (rotated by the wrapper). It is a smoky, near-black core with a blood-red
// edge. Waves run along the band, and the band fades to nothing at its ends.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_seconds = 0.0;
// Fraction of the field width where the surge starts (the mouth).
uniform float start_fraction = 0.0;
// Fraction of the field width where the surge head is now.
uniform float head_fraction = 0.0;

void fragment() {
	float across = UV.y - 0.5;
	// Dark smoky core along the surge axis.
	float core = exp(-pow(across * 5.5, 2.0));
	// Wider blood-red edge around it.
	float edge = exp(-pow(across * 2.6, 2.0));
	// Slow waves that roll along the surge.
	float wave = 0.75 + 0.25 * sin(UV.x * 26.0 - time_seconds * 7.0 + sin(time_seconds * 2.3 + UV.x * 6.0) * 1.5);
	// Lit from the mouth to the head, with a soft tail at the head.
	float ahead = step(start_fraction, UV.x) * (1.0 - smoothstep(head_fraction - 0.05, head_fraction, UV.x));
	float alpha = (core * 0.55 + edge * 0.3) * ahead * wave * intensity;
	vec3 colour = mix(vec3(0.07, 0.00, 0.01), vec3(0.88, 0.06, 0.10), edge * 0.8);
	COLOR = vec4(colour, alpha);
}
