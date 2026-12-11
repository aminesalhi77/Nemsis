shader_type canvas_item;

// Animate the actual painted portal rather than placing a mismatched icon on it.
// The elliptical feather leaves the surrounding stonework undisturbed.
void fragment() {
    vec2 p = UV - vec2(0.5);
    float radius = length(p * 2.0);
    float influence = 1.0 - smoothstep(0.20, 0.95, radius);
    float angle = TIME * 0.45 * influence + 0.20 * sin(TIME * 1.1 + radius * 8.0) * influence;
    float c = cos(angle);
    float s = sin(angle);
    vec2 uv = vec2(c * p.x - s * p.y, s * p.x + c * p.y) + vec2(0.5);
    vec4 art = texture(TEXTURE, clamp(uv, vec2(0.001), vec2(0.999)));
    float feather = 1.0 - smoothstep(0.72, 0.98, radius);
    float pulse = 1.0 + 0.12 * sin(TIME * 1.8 + radius * 5.0);
    COLOR = vec4(art.rgb * pulse, art.a * feather);
}
