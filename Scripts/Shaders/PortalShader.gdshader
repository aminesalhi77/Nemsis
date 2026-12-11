shader_type canvas_item;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
void fragment() {
    vec2 p = (UV - vec2(0.5)) * vec2(1.0, 1.12);
    float radius = length(p) * 2.0;
    float angle = atan(p.y, p.x) + radius * 5.5 - TIME * 0.9;
    vec2 flow = vec2(angle / 6.2831853, radius * 0.65 - TIME * 0.12);
    float noise = texture(noise_tex, flow).r;
    float arms = 0.5 + 0.5 * sin(angle * 3.0 + radius * 8.0 + noise * 3.0);
    vec3 col = mix(vec3(0.12, 0.02, 0.25), vec3(0.75, 0.28, 1.0), arms * 0.65 + noise * 0.25);
    float alpha = (1.0 - smoothstep(0.78, 1.0, radius)) * 0.95;
    COLOR = vec4(col, alpha);
}
