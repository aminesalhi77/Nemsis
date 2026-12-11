shader_type canvas_item;
// Explicit animation clock: one full pressure cycle matches the 12s idle.
uniform float reactor_clock = 0.0;
varying vec4 vertex_tint;
void vertex() {
    vertex_tint = COLOR;
}
void fragment() {
    vec4 original = texture(TEXTURE, UV);
    float green = smoothstep(0.04, 0.30, original.g - original.r) * smoothstep(0.04, 0.30, original.g - original.b);
    float cycle = 0.78 + 0.22 * sin(reactor_clock * 1.04719755 - 0.6);
    float pulse = mix(1.0, cycle, green);
    COLOR = vec4(original.rgb * pulse, original.a) * vertex_tint;
}
