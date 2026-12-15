shader_type canvas_item;
render_mode blend_add, unshaded;

// Pyro Cinder Cast fire. Flame tongues lick off the bolt, with a white-hot core, an orange
// body, a red edge and a hotter head. The field spans the bolt from the orb to past the
// target, in bolt space (rotated by the wrapper). Only the part behind the head burns.
// Everything is driven by time and bolt progress, so scrubbing stays stable.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_seconds = 0.0;
// Fraction of the field width where the bolt starts (the orb).
uniform float start_fraction = 0.0;
// Fraction of the field width where the bolt head is now.
uniform float head_fraction = 0.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float across = UV.y - 0.5;
	float along = UV.x;
	// Two noise layers scroll along the bolt and rise across it, so the tongues lick and fall.
	float n1 = value_noise(vec2(along * 26.0 - time_seconds * 16.0, UV.y * 4.0 + time_seconds * 3.0));
	float n2 = value_noise(vec2(along * 61.0 - time_seconds * 31.0, UV.y * 9.0 - time_seconds * 6.0));
	float tongue = 0.6 * n1 + 0.4 * n2;
	// The body width follows the tongues, so the edge flickers instead of forming a smooth band.
	float width = 3.2 + 3.0 * tongue;
	float wide = across * width;
	float body = exp(-wide * wide);
	float halo_x = across * 2.2;
	float halo = exp(-halo_x * halo_x);
	float core_x = across * 9.0;
	float core = exp(-core_x * core_x);
	// Lit from the orb to the head, with a soft tail at the head.
	float ahead = step(start_fraction, along) * (1.0 - smoothstep(head_fraction - 0.05, head_fraction, along));
	// The head burns hotter than the tail.
	float head_x = (along - head_fraction) * 14.0;
	float head_heat = exp(-head_x * head_x);
	float heat = clamp(core * 0.9 + body * 0.6 + head_heat * 0.5, 0.0, 1.0);
	vec3 edge_colour = vec3(1.0, 0.22, 0.04);
	vec3 body_colour = vec3(1.0, 0.55, 0.12);
	vec3 core_colour = vec3(1.0, 0.96, 0.78);
	vec3 colour = mix(edge_colour, body_colour, smoothstep(0.1, 0.6, body));
	colour = mix(colour, core_colour, smoothstep(0.55, 1.0, core));
	float alpha = (body * 0.7 + halo * 0.3 + core * 0.4) * ahead * (0.6 + 0.4 * tongue) * intensity;
	COLOR = vec4(colour * (0.7 + 0.5 * heat), clamp(alpha, 0.0, 1.0) * 0.9);
}
