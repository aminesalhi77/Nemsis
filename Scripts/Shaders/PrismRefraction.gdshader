shader_type canvas_item;
// Sampled by the rig so glints, charge and shutdown follow preview scrubbing.
uniform float prism_clock = 0.0;
uniform float light_level : hint_range(0.0, 1.0) = 1.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    vec4 original = texture(TEXTURE, UV);
    float peak = max(max(original.r, original.g), original.b);
    float glint = pow(max(0.0, sin(prism_clock * 2.4 + UV.x * 14.0 + UV.y * 9.0)), 12.0);
    float colored = smoothstep(0.3, 0.8, peak);
    vec3 shimmer = vec3(0.08, 0.09, 0.12) * glint * colored * light_level;
    float flicker = 1.0 - hurt * 0.25 * (0.5 + 0.5 * sin(prism_clock * 19.0));
    vec3 dimmed = mix(original.rgb * 0.55, original.rgb * flicker, light_level);
    vec3 color = dimmed + shimmer + vec3(0.1, 0.11, 0.14) * charge * colored * light_level;
    COLOR = vec4(color, original.a) * vertex_tint;
}
