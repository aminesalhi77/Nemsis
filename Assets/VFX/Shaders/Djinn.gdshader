shader_type canvas_item;

// Djinn shader motion. A gentle shimmer moves the smoke, and the bright parts
// (the gem and the eye glow) pulse. Shared by the smoke, wind and head sprites.
uniform float glow : hint_range(0.0, 3.0) = 1.0;
uniform float shimmer : hint_range(0.0, 0.05) = 0.01;
uniform float speed = 1.4;

void fragment() {
	vec2 uv = UV;
	uv.x += sin(uv.y * 18.0 + TIME * speed) * shimmer;
	uv.y += cos(uv.x * 14.0 - TIME * speed) * shimmer * 0.6;
	vec4 c = texture(TEXTURE, uv);
	float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float pulse = 0.5 + 0.5 * sin(TIME * 2.4);
	float hot = smoothstep(0.7, 0.95, luma);
	c.rgb += hot * pulse * glow * vec3(0.25, 0.45, 0.6);
	COLOR = c * COLOR;
}
