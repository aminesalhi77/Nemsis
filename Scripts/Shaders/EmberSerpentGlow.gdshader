shader_type canvas_item;
// Explicit rig clock, not TIME: seek and pause remain deterministic.
uniform float ember_clock = 0.0;
uniform float ember_power : hint_range(0.0, 1.0) = 1.0;
uniform float flare : hint_range(0.0, 1.0) = 0.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;
void vertex() {
    vertex_tint = COLOR;
}
void fragment() {
    vec4 original = texture(TEXTURE, UV);
    float heat = smoothstep(0.07, 0.27, original.r - original.b) * smoothstep(0.03, 0.17, original.r - original.g);
    float flicker = 0.88 + 0.12 * sin(ember_clock * 5.0 + UV.x * 22.0 + UV.y * 13.0);
    float pulse = mix(0.18, flicker * (1.0 - hurt * 0.35) + flare * 0.16, ember_power);
    vec3 color = mix(original.rgb, original.rgb * pulse, heat);
    COLOR = vec4(color, original.a) * vertex_tint;
}
