shader_type canvas_item;
// The rig supplies this clock, so effects stop with the animation and scrub.
uniform float water_clock = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    vec4 original = texture(TEXTURE, UV);
    float blue = smoothstep(0.01, 0.16, original.b - original.r);
    vec2 p = UV / TEXTURE_PIXEL_SIZE;
    float caustic = pow(max(0.0, sin(p.x * 0.035 + sin(p.y * 0.023 + water_clock * 1.8) * 1.8 + water_clock * 2.0)), 9.0);
    vec3 color = original.rgb + vec3(0.02, 0.09, 0.1) * caustic * blue * (1.0 - dissolve);
    color = mix(color, color * vec3(0.55, 0.9, 1.05), dissolve * 0.55);
    COLOR = vec4(color, original.a * (1.0 - dissolve)) * vertex_tint;
}
