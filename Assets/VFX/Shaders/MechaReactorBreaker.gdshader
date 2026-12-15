shader_type canvas_item;
render_mode blend_add, unshaded;

// Cyan reactor shock for Mecha's Reactor Breaker. The field spans the punch from the fist to
// past the target, in fist space (rotated by the wrapper). Only the part behind the head
// glows. A fast electric flicker runs along the core, and the outer edge falls into the halo.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_seconds = 0.0;
// Fraction of the field width where the punch starts (the fist).
uniform float start_fraction = 0.0;
// Fraction of the field width where the punch head is now.
uniform float head_fraction = 0.0;

void fragment() {
	float across = UV.y - 0.5;
	// Hot core along the punch axis.
	float core = exp(-pow(across * 7.0, 2.0));
	// Wider cyan halo around it.
	float halo = exp(-pow(across * 3.2, 2.0));
	// Fast electric flicker that runs along the punch.
	float flicker = 0.7 + 0.3 * sin(UV.x * 48.0 - time_seconds * 26.0 + sin(time_seconds * 9.0 + UV.x * 11.0) * 2.0);
	// Lit from the fist to the head, with a short soft tail at the head.
	float ahead = step(start_fraction, UV.x) * (1.0 - smoothstep(head_fraction - 0.04, head_fraction, UV.x));
	float glow = (core * 0.7 + halo * 0.3) * ahead * flicker * intensity;
	vec3 colour = mix(vec3(0.25, 0.85, 1.0), vec3(0.85, 1.0, 1.0), core);
	COLOR = vec4(colour, glow * 0.85);
}
