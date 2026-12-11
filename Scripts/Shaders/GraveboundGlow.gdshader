shader_type canvas_item;
// Shared rig clock drives spectral light without moving the painted silhouette.
uniform float grave_clock = 0.0;
uniform float grave_power : hint_range(0.0, 1.0) = 1.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    vec4 original = texture(TEXTURE, UV);
    float purple = smoothstep(0.08, 0.34, original.b - original.g) * smoothstep(0.03, 0.22, original.r - original.g);
    float pulse = 0.8 + 0.2 * sin(grave_clock * 2.4 + UV.y * 5.0);
    float flicker = 1.0 - hurt * 0.45 * (0.5 + 0.5 * sin(grave_clock * 19.0));
    float energy = mix(0.18, pulse * flicker + charge * 0.28, grave_power);
    vec3 color = mix(original.rgb, original.rgb * energy, purple);
    COLOR = vec4(color, original.a) * vertex_tint;
}
