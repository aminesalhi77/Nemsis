shader_type canvas_item;

// Re-light only the existing cyan glyph; alpha feathers into the original art.
void fragment() {
    vec4 art = texture(TEXTURE, UV);
    vec2 p = (UV - vec2(0.5)) * 2.0;
    float radius = length(p);
    float feather = 1.0 - smoothstep(0.68, 0.98, radius);
    float cyan = smoothstep(0.02, 0.18, art.b - art.r) * smoothstep(0.12, 0.45, art.g);
    float pulse = 0.5 + 0.5 * sin(TIME * 1.25);
    vec3 lit = art.rgb * (1.0 + 0.20 * pulse * cyan) + vec3(0.0, 0.035, 0.05) * pulse * cyan;
    COLOR = vec4(lit, feather * cyan * 0.75);
}
