shader_type canvas_item;

// Djinn shader motion. A gentle shimmer moves the smoke, the bright parts (the gem
// and the eye glow) pulse, and an eyelid closes over each eye when blink rises.
// Shared by the smoke, wind and head sprites. The eye boxes are in UV of head.png.
uniform float glow : hint_range(0.0, 3.0) = 1.0;
uniform float shimmer : hint_range(0.0, 0.05) = 0.01;
uniform float speed = 1.4;
uniform vec4 eye_a = vec4(0.446, 0.704, 0.661, 0.830);
uniform vec4 eye_b = vec4(0.750, 0.733, 0.884, 0.852);
uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform vec3 lid_color = vec3(0.22, 0.27, 0.34);

float lid_cover(vec4 box, vec2 p, float closing) {
	if (p.x < box.x || p.x > box.z || p.y < box.y || p.y > box.w) {
		return 0.0;
	}
	float edge = box.y + (box.w - box.y) * closing;
	return step(p.y, edge);
}

void fragment() {
	vec2 uv = UV;
	uv.x += sin(uv.y * 18.0 + TIME * speed) * shimmer;
	uv.y += cos(uv.x * 14.0 - TIME * speed) * shimmer * 0.6;
	vec4 c = texture(TEXTURE, uv);
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float pulse = 0.5 + 0.5 * sin(TIME * 2.4);
	float hot = smoothstep(0.7, 0.95, luma);
	c.rgb += hot * pulse * glow * vec3(0.25, 0.45, 0.6);
	float cover = max(lid_cover(eye_a, UV, blink), lid_cover(eye_b, UV, blink));
	c.rgb = mix(c.rgb, lid_color, cover);
	COLOR = c * COLOR;
}
