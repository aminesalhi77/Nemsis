shader_type canvas_item;
// A sampled presentation clock keeps the shadow in sync with scrubbing.
uniform float shadow_clock = 0.0;
uniform float fade_out : hint_range(0.0, 1.0) = 0.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    vec4 original = texture(TEXTURE, UV);
    float violet = smoothstep(0.01, 0.15, original.b - original.g);
    float pulse = 0.5 + 0.5 * sin(shadow_clock * 2.0 + UV.y * 6.0 + sin(UV.x * 8.0));
    vec3 color = original.rgb + vec3(0.025, 0.006, 0.06) * violet * pulse;
    color += vec3(0.07, 0.008, 0.15) * violet * charge;
    color *= 1.0 - hurt * 0.3 * (0.5 + 0.5 * sin(shadow_clock * 19.0));
    COLOR = vec4(color, original.a * (1.0 - fade_out)) * vertex_tint;
}
