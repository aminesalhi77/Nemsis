shader_type canvas_item;
render_mode blend_add, unshaded;

// Cool torrent glow for Aqua's Tidal Surge. The field spans the torrent from the orb
// to past the target, in surge space (rotated by the wrapper). Only the water behind
// the front glows. A moving sheen runs along the body, and the band edges get a bright lip.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float time_seconds = 0.0;
// Fraction of the field width where the torrent starts (the orb).
uniform float start_fraction = 0.0;
// Fraction of the field width where the torrent front is now.
uniform float front_fraction = 0.0;

void fragment() {
	float across = UV.y - 0.5;
	// Broad body of the torrent.
	float body = exp(-pow(across * 4.2, 2.0));
	// Bright lip along both edges of the band.
	float lip = exp(-pow((abs(across) - 0.36) * 22.0, 2.0));
	// Lit from the orb to the front, with a soft tail at the front.
	float ahead = step(start_fraction, UV.x) * (1.0 - smoothstep(front_fraction - 0.06, front_fraction, UV.x));
	// Sheen that runs along the torrent.
	float sheen = 0.6 + 0.4 * sin(UV.x * 55.0 - time_seconds * 12.0 + across * 6.0);
	float glow = (body * 0.45 + lip * 0.8) * ahead * sheen * intensity;
	COLOR = vec4(vec3(0.45, 0.92, 1.0), glow * 0.8);
}
