shader_type canvas_item;
render_mode blend_add, unshaded;

// Hot cinder-bolt glow for Pyro's Cinder Cast. The field spans the bolt from the orb to
// past the target, in bolt space (rotated by the wrapper). Only the part behind the head
// glows. A fast flicker runs along the core, and the outer edge falls off into the halo.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_seconds = 0.0;
// Fraction of the field width where the bolt starts (the orb).
uniform float start_fraction = 0.0;
// Fraction of the field width where the bolt head is now.
uniform float head_fraction = 0.0;

void fragment() {
	float across = UV.y - 0.5;
	// Hot core along the bolt axis.
	float core = exp(-pow(across * 6.0, 2.0));
	// Wider halo around it.
	float halo = exp(-pow(across * 3.0, 2.0));
	// Flicker that runs along the bolt and wobbles over time.
	float flicker = 0.7 + 0.3 * sin(UV.x * 40.0 - time_seconds * 20.0 + sin(time_seconds * 7.0 + UV.x * 9.0) * 2.0);
	// Lit from the orb to the head, with a short soft tail at the head.
	float ahead = step(start_fraction, UV.x) * (1.0 - smoothstep(head_fraction - 0.04, head_fraction, UV.x));
	float glow = (core * 0.7 + halo * 0.3) * ahead * flicker * intensity;
	vec3 colour = mix(vec3(1.0, 0.45, 0.1), vec3(1.0, 0.9, 0.6), core);
	COLOR = vec4(colour, glow * 0.85);
}
