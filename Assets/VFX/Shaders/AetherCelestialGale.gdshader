shader_type canvas_item;
render_mode blend_add, unshaded;

// Pale celestial wind band for Aether's Celestial Gale. The field spans the gale from the
// torso to past the target, in gale space (rotated by the wrapper). Only the part behind the
// head glows. A slow ripple runs along the band, and the outer edge falls off into the halo.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_seconds = 0.0;
// Fraction of the field width where the gale starts (the torso).
uniform float start_fraction = 0.0;
// Fraction of the field width where the gale head is now.
uniform float head_fraction = 0.0;

void fragment() {
	float across = UV.y - 0.5;
	// Bright crest along the band axis.
	float band = exp(-pow(across * 4.5, 2.0));
	// Wider, softer halo around it.
	float halo = exp(-pow(across * 2.2, 2.0));
	// Ripple that runs along the gale and wobbles over time.
	float ripple = 0.65 + 0.35 * sin(UV.x * 26.0 - time_seconds * 9.0 + across * 14.0);
	// Lit from the torso to the head, with a short soft tail at the head.
	float ahead = step(start_fraction, UV.x) * (1.0 - smoothstep(head_fraction - 0.05, head_fraction, UV.x));
	float glow = (band * 0.6 + halo * 0.4) * ripple * ahead * intensity;
	vec3 colour = mix(vec3(0.5, 0.85, 1.0), vec3(0.95, 1.0, 1.0), band);
	COLOR = vec4(colour, glow * 0.6);
}
