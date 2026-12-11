shader_type canvas_item;
// Rig-sampled power keeps core/eye flicker deterministic during scrubbing.
uniform float power_clock = 0.0;
uniform float power_level : hint_range(0.0, 1.0) = 1.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    vec4 original = texture(TEXTURE, UV);
    float cyan = smoothstep(0.08, 0.32, original.g - original.r) * smoothstep(0.08, 0.3, original.b - original.r);
    float pulse = 0.88 + 0.12 * sin(power_clock * 3.2);
    float flicker = 1.0 - hurt * 0.55 * (0.5 + 0.5 * sin(power_clock * 22.0));
    float energy = mix(0.12, pulse * flicker + charge * 0.38, power_level);
    vec3 color = mix(original.rgb, original.rgb * energy, cyan);
    COLOR = vec4(color, original.a) * vertex_tint;
}
