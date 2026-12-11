shader_type canvas_item;
// The clock is driven by the rig, so pausing and scrubbing pause the fire too.
uniform float flame_clock = 0.0;
uniform float flame_strength : hint_range(0.0, 1.0) = 1.0;
varying vec4 vertex_tint;

void vertex() {
    vertex_tint = COLOR;
}

void fragment() {
    vec4 original = texture(TEXTURE, UV);
    // Only the painted orange/yellow pixels flicker; the dark body stays still.
    float heat = smoothstep(0.28, 0.7, original.r) * smoothstep(0.04, 0.2, original.r - original.b);
    float flicker = sin(flame_clock * 8.0 + UV.y * 34.0) * sin(flame_clock * 5.1 + UV.x * 29.0);
    float shift = 0.004 * flicker * flame_strength;
    vec3 displaced = texture(TEXTURE, clamp(UV + vec2(shift, shift * 0.7), vec2(0.0), vec2(1.0))).rgb;
    vec3 animated = mix(original.rgb, displaced, 0.25 * heat * flame_strength);
    animated *= mix(1.0, mix(0.65, 1.0, flame_strength), heat);
    animated *= 1.0 + heat * flame_strength * (0.08 * flicker + 0.04 * sin(flame_clock * 11.0));
    COLOR = vec4(animated, original.a) * vertex_tint;
}
