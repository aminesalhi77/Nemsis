shader_type canvas_item;
// Driven by the rig's presentation clock, not wall time.
uniform float aether_clock = 0.0;
uniform float fade_out : hint_range(0.0, 1.0) = 0.0;
uniform float surge : hint_range(0.0, 1.0) = 0.0;
uniform float hurt : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    vec4 original = texture(TEXTURE, UV);
    float blue = smoothstep(0.02, 0.22, original.b - original.r * 0.82);
    float gleam = 0.5 + 0.5 * sin(aether_clock * 2.2 + UV.y * 5.0);
    vec3 color = original.rgb + vec3(0.015, 0.05, 0.075) * blue * gleam;
    color += vec3(0.04, 0.12, 0.16) * blue * surge;
    color *= 1.0 - hurt * 0.38 * (0.5 + 0.5 * sin(aether_clock * 22.0));
    COLOR = vec4(color, original.a * (1.0 - fade_out)) * vertex_tint;
}
