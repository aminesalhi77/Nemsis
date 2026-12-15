shader_type canvas_item;
render_mode blend_add, unshaded;

// Prism Spectrum Fracture: the beam's glow and dispersion. The field is rotated to
// the beam, so uv.x runs from the socket (beam_start) to the contact (beam_end) and
// uv.y runs across the beam. The native library drives the geometry; this shader only
// renders the light. It is additive and unshaded, and it does not depend on the
// project's lighting or renderer settings.

uniform float intensity = 0.0; // 0..1, from the beam's travel and fade on the clock
uniform float time_seconds = 0.0;
uniform float beam_start = 0.0; // uv.x at the socket
uniform float beam_end = 1.0;   // uv.x at the contact

vec3 spectrum(float hue) {
	return 0.5 + 0.5 * cos(6.2831853 * (hue + vec3(0.0, 0.333, 0.667)));
}

void fragment() {
	float span = max(beam_end - beam_start, 0.0001);
	float along = clamp((UV.x - beam_start) / span, 0.0, 1.0);
	// Distance across the beam, as a fraction of the field height.
	float across = UV.y - 0.5;
	float across_abs = abs(across);

	// Narrow hot core and wide halo.
	float core = exp(-(across_abs * across_abs) / (0.012 * 0.012));
	float halo = exp(-(across_abs * across_abs) / (0.08 * 0.08));

	// Dispersion: hue drifts along the beam and splits by distance across it.
	float hue = fract(along * 0.9 - time_seconds * 0.35 + across * 1.6);
	vec3 colour = spectrum(hue);

	// Refraction stripes that travel along the beam.
	float stripe = 0.5 + 0.5 * sin(along * 46.0 - time_seconds * 9.0 + across * 18.0);
	stripe = smoothstep(0.55, 1.0, stripe);

	// Fade at both ends so the glow never hard-cuts at the socket or the contact.
	float ends = smoothstep(0.0, 0.06, along) * (1.0 - smoothstep(0.94, 1.0, along));

	float energy = (halo * 0.55 + core * 1.25 + stripe * halo * 0.25) * ends;
	vec3 hot = mix(colour, vec3(1.0, 0.98, 0.94), core * 0.7);
	COLOR = vec4(hot * energy * intensity, clamp(energy * intensity, 0.0, 1.0));
}
